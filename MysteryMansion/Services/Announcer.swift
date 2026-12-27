import AVFoundation

@MainActor
protocol Announcing: AnyObject {
    var onSpeakingChange: ((Bool) -> Void)? { get set }
    /// Calls `completion` once with whether the voice finished, unless
    /// `stop()` or another `speak` comes first.
    func speak(_ text: String, completion: ((Bool) -> Void)?)
    func keyBeep()
    func privateChime()
    func stop()
}

extension Announcing {
    func speak(_ text: String) { speak(text, completion: nil) }
}

/// Speaks with the built-in iOS voice and plays the keypad tones.
@MainActor
final class Announcer: NSObject, Announcing {
    var onSpeakingChange: ((Bool) -> Void)?

    private let synthesizer = AVSpeechSynthesizer()
    private var current: AVSpeechUtterance?
    private var completion: ((Bool) -> Void)?
    /// Gives up on a voice that never starts or never finishes, so a result
    /// waiting on it still appears.
    private var watchdog: Task<Void, Never>?
    private lazy var voice = Self.preferredVoice()
    private lazy var beepPlayer = Self.tonePlayer(frequency: 480, length: 0.07, count: 1)
    private lazy var chimePlayer = Self.tonePlayer(frequency: 825, length: 0.13, count: 3)

    override init() {
        super.init()
        synthesizer.delegate = self
        // Playback is heard even with the silent switch on. Mixing leaves
        // any game-night music playing.
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: .mixWithOthers)
    }

    func speak(_ text: String, completion: ((Bool) -> Void)?) {
        stop()
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.93
        utterance.pitchMultiplier = 0.84
        current = utterance
        self.completion = completion
        if completion != nil { startWatchdog(.seconds(4.5)) }
        synthesizer.speak(utterance)
    }

    func keyBeep() { play(beepPlayer) }
    func privateChime() { play(chimePlayer) }

    func stop() {
        watchdog?.cancel()
        completion = nil
        current = nil
        synthesizer.stopSpeaking(at: .immediate)
        onSpeakingChange?(false)
    }

    private func play(_ player: AVAudioPlayer?) {
        player?.currentTime = 0
        player?.play()
    }

    fileprivate func speechChanged(
        _ id: ObjectIdentifier, isSpeaking: Bool, didSucceed: Bool
    ) {
        // Ignore late events from an utterance that was replaced.
        guard let current, ObjectIdentifier(current) == id else { return }
        if isSpeaking {
            if completion != nil { startWatchdog(.seconds(6)) }
            onSpeakingChange?(true)
        } else {
            finish(didSucceed: didSucceed)
        }
    }

    private func startWatchdog(_ limit: Duration) {
        watchdog?.cancel()
        watchdog = Task { [weak self] in
            try? await Task.sleep(for: limit)
            guard !Task.isCancelled else { return }
            self?.finish(didSucceed: false)
        }
    }

    private func finish(didSucceed: Bool) {
        let completion = self.completion
        stop()
        completion?(didSucceed)
    }

    /// A natural male English voice if one is installed, best quality first.
    private static func preferredVoice() -> AVSpeechSynthesisVoice? {
        func rank(_ voice: AVSpeechSynthesisVoice) -> Int {
            voice.quality.rawValue * 2 + (voice.language == "en-US" ? 1 : 0)
        }
        return AVSpeechSynthesisVoice.speechVoices()
            .filter {
                $0.language.hasPrefix("en") && $0.gender == .male
                    && $0.identifier.hasPrefix("com.apple.voice.")
                    && !$0.voiceTraits.contains(.isNoveltyVoice)
            }
            .max { rank($0) < rank($1) }
            ?? AVSpeechSynthesisVoice(language: "en-US")
    }

    /// Builds a short fading tone, repeated `count` times, as a WAV in memory.
    private static func tonePlayer(frequency: Double, length: Double, count: Int) -> AVAudioPlayer? {
        let sampleRate = 44_100.0
        let spacing = 0.15
        let volume = 0.12
        let total = Int((Double(count - 1) * spacing + length) * sampleRate)
        var samples = [Int16](repeating: 0, count: total)
        for tone in 0..<count {
            let start = Int(Double(tone) * spacing * sampleRate)
            for offset in 0..<Int(length * sampleRate) where start + offset < total {
                let time = Double(offset) / sampleRate
                let fade = pow(0.0025, time / length)
                let wave = sin(2 * .pi * frequency * time)
                samples[start + offset] = Int16(wave * fade * volume * Double(Int16.max))
            }
        }

        var wav = Data()
        func append<T: FixedWidthInteger>(_ value: T) {
            withUnsafeBytes(of: value.littleEndian) { wav.append(contentsOf: $0) }
        }
        let byteCount = UInt32(samples.count * 2)
        wav.append(contentsOf: "RIFF".utf8)
        append(36 + byteCount)
        wav.append(contentsOf: "WAVEfmt ".utf8)
        append(UInt32(16))
        append(UInt16(1)) // PCM
        append(UInt16(1)) // mono
        append(UInt32(sampleRate))
        append(UInt32(sampleRate) * 2)
        append(UInt16(2))
        append(UInt16(16))
        wav.append(contentsOf: "data".utf8)
        append(byteCount)
        samples.forEach { append($0) }

        let player = try? AVAudioPlayer(data: wav)
        player?.prepareToPlay()
        return player
    }
}

extension Announcer: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance
    ) {
        report(utterance, isSpeaking: true)
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance
    ) {
        report(utterance, isSpeaking: false)
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance
    ) {
        report(utterance, isSpeaking: false, didSucceed: false)
    }

    nonisolated private func report(
        _ utterance: AVSpeechUtterance, isSpeaking: Bool, didSucceed: Bool = true
    ) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in speechChanged(id, isSpeaking: isSpeaking, didSucceed: didSucceed) }
    }
}

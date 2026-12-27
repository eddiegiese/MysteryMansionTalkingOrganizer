# iOS Organizer Implementation Plan

**Goal:** A native iPhone and iPad version of the Mystery Mansion talking organizer.

**Architecture:** `Game` is a pure value type holding the rules. `OrganizerModel` owns a `Game` plus the keypad entry and turns presses into state, speech and saves. SwiftUI views only draw the model.

**Tech Stack:** Swift 5 mode, SwiftUI, AVFoundation, XCTest. iOS 17+, Xcode 16+ (synchronized folders). No dependencies.

**Spec:** `docs/superpowers/specs/2026-12-26-ios-organizer-design.md`; behavior from `Mystery-Mansion-Organizer.html`.

**Execution:** Inline, in the session that wrote it. Swift cannot be compiled on the authoring PC, so every "run tests" step happens on the Mac with Cmd+U.

## Review Focus
- Damaged or outdated save file: start a fresh game, never crash.
- App leaves the foreground while a private clue shows: the clue is hidden.
- Private clue replayed with Repeat or Enter: chime only, never the text.
- A fourth digit, or digits during a yes/no question: ignored.
- Saving fails: play continues and a notice appears.

## Tasks
- [x] **1. Rules** (`Game/Furniture.swift`, `Game/Game.swift`, `Game/Game+Setup.swift`, `Game/Game+Rules.swift`)
  Produces `Game.init(using:)`, `mutating enter(code:)`, `mutating answer(_:)`.
  Tests (`GameTests`): all 35 pieces placed once; 10 draws reachable without a key in every seed; clues true; locks, draws, take, trap, check and winning flow; Codable round trip.
- [x] **2. Model and services** (`App/OrganizerModel.swift`, `Services/Announcer.swift`, `Services/GameStore.swift`)
  Tests (`OrganizerModelTests`): the Review Focus list, entry editing, power, sound, new game.
- [x] **3. Screens** (`Views/*`): banner and console, LCD, keys, room log, help, new game alert, keyboard shortcuts, haptics, VoiceOver labels.
- [x] **4. Project** (`MysteryMansion.xcodeproj`, `Assets.xcassets`, `README.md`): shared scheme, artwork, icon.
- [ ] **5. Mac check:** Cmd+U passes; then run on iPhone and iPad.

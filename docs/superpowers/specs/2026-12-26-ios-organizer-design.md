# Mystery Mansion Organizer for iOS: design

**Intent:** Replace the browser-based talking organizer with a native app that sits beside the physical 1990s board on game night. Source of truth for behavior: `Mystery-Mansion-Organizer.html`, as updated 2026-12-26.

**Status:** Approved in conversation 2026-12-26 (native Xcode project, built on the user's Mac).

## Goals
- Same rules, codes, clue text and odds as the HTML.
- Same look: mansion artwork, brass-trimmed console, green LCD, cream keys.
- iPhone portrait; iPad portrait or landscape (side by side).
- Built-in iOS voice, audible with the silent switch on; Sound button mutes.
- Private clues are never spoken; they hide after 12 seconds or on leaving the app.
- Light haptics; screen stays awake during play; game resumes after relaunch.
- Room log, How to play, New game confirmation.
- Hardware keyboard shortcuts as in the HTML.

## Updates carried over from the 2026-12-26 HTML revision
- Names: Stove, Whirlpool, Music Room, Living Room, Gym.
- Rule-out clues read "The money is not in the ...", without codes or room numbers.
- A clue never rules out a piece that shares the hiding place's name.
- After a furniture code, the voice names the piece first; the result appears and is spoken once it finishes. With sound off, the result appears at once.
- Card questions have no "Show your card" heading; How to play drops the matching sentence.
- Not carried over: the HTML's upgrade of older browser saves. No earlier app version has saves.

## Numbered names (app and HTML, 2026-12-26)
- Pieces that share a name always give their code: dining chairs 111 and 112, black armchairs 244 and 311, white armchairs 312 and 313. The voice reads it digit by digit. "Dining chair 1/2" are now "Dining chair 111/112".

## Non-goals
Save HTML copy, the "Voice unavailable" note (the iOS voice is built in), accounts, ads, networking, App Store submission.

## Approaches
1. **Native SwiftUI (chosen):** dependable voice, haptics, proper layouts; rules must be ported.
2. **Web view wrapper:** quickest, but weaker voice behavior and feel.
3. **Home-screen web app:** no Mac needed, but needs hosting and is not a real app.

## Constraints
- Written on Windows, where it cannot be compiled. First compile and test run happen on the Mac.
- No third-party dependencies. iOS 17 or later.

## Builder's calls
- Swift 5 language mode; one app target and one unit-test target; shared scheme.
- Rules are pure value types with an injected random generator, so tests are repeatable.

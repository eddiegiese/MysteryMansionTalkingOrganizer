# Mystery Mansion Talking Organizer

An unofficial companion for the 1990s electronic edition board game. It takes
the place of the talking organizer: enter a room or furniture code, and it
speaks and shows what you find. You still need the board, pawns, furniture,
dice and ten clue cards.

There are two versions, meant to have the same rules, clues and wording:

- **Web page:** `Mystery-Mansion-Organizer.html`, one file that runs in a browser
- **iPhone and iPad app:** the Xcode project, `MysteryMansion.xcodeproj`

Both work without an internet connection or an account.

![The Mystery Mansion talking organizer web page: a moonlit mansion beside a console with a green display and keypad](docs/screenshot.png)

## Web page

Download `Mystery-Mansion-Organizer.html` and open it in a current browser on a
computer. The artwork, rules and code are all inside that one file, so there is
nothing to install or build.

- **Voice:** uses the browser's own speech. Press **Repeat** to test it. If you
  hear nothing, check **Sound on** and try another browser.
- **Saving:** the game in progress is kept in that browser. It doesn't move to
  another browser or device, or to the app.
- **Keyboard:** 1 to 4 and Enter, Y or N, R for Repeat, Escape for Clear, and
  Backspace to correct a digit.
- **Sharing:** send someone the file, or use **How to play > Save HTML copy**.

GitHub shows the file's code instead of running it. Use the download button on
the file's page, then open the downloaded copy.

## iPhone and iPad app

Needs a Mac with Xcode 16 or later, and iOS 17 or later on the device.

### First run on your Mac

1. Download or clone this repository on the Mac and open `MysteryMansion.xcodeproj`.
2. Pick an iPhone simulator at the top of the window and press **Cmd+U**.
   This compiles the app and runs the rule tests.
3. Press **Cmd+R** to play it in the simulator.

### Put it on your iPhone or iPad

1. In Xcode, open **Settings > Accounts** and add your Apple ID.
2. Select the MysteryMansion project, then the MysteryMansion target, then
   **Signing & Capabilities**, and choose your team. If you are not the
   project owner, also change the bundle identifier to one of your own.
3. Connect the device, choose it at the top of the window and press **Cmd+R**.
4. If asked, turn on **Settings > Privacy & Security > Developer Mode** on the
   device, and trust your certificate under **General > VPN & Device Management**.

With a free Apple ID the app stops opening after 7 days. Press Cmd+R again to
renew it. A paid developer account extends this to a year.

### Share it with TestFlight

Needs a paid Apple Developer membership.

1. In App Store Connect, open **Apps**, add a new iOS app and choose the app's
   bundle identifier.
2. In Xcode, choose **Any iOS Device** at the top of the window, then
   **Product > Archive**.
3. In the Organizer window, choose **Distribute App**, then
   **App Store Connect**, and upload.
4. In App Store Connect, open the app's **TestFlight** tab, create an external
   testing group, add the build and invite people by email. Apple reviews
   the first build before the invitation goes out.

Raise **Build** under the target's **General** tab before each new upload.
Each build works for 90 days.

### Voice

The app uses the best English male voice installed. For a more natural one,
download an Enhanced voice under **Settings > Accessibility > Spoken Content >
Voices** (**Read & Speak** on newer versions).

## Where things are

- `Mystery-Mansion-Organizer.html`: the complete web version
- `MysteryMansion/Game`: the rules, with no interface code
- `MysteryMansion/App`: key presses, display text, saving
- `MysteryMansion/Services`: voice, tones and the save file
- `MysteryMansion/Views`: the screens
- `MysteryMansionTests`: automated tests for the app
- `docs`: design notes and build plan

## Changing the rules or wording

The two versions share no code. A change to codes, clues or messages has to be
made in both the HTML file and `MysteryMansion/Game`, then checked with
**Cmd+U** in Xcode. The tests cover only the app.

## Copyright

© 2026 Eddie Giese. All rights reserved. Not affiliated with or endorsed by the game's publisher.

# Put AshuOS on an iPhone

You need the Mac with this project, an iPhone, a cable and an Apple account. A free account is enough.

## The first time

1. **Connect the iPhone** to the Mac with the cable. Unlock it and tap **Trust**.
2. **Add your Apple account to Xcode:** open Xcode, then Settings, then Accounts, and sign in.
3. **Choose who signs the app:**
   ```sh
   open ios/Runner.xcworkspace
   ```
   In Xcode, select **Runner** on the left, then the **Runner** target, then **Signing & Capabilities**. Under **Team**, choose your name with "Personal Team".
4. **Switch on Developer Mode** on the iPhone: Settings, then Privacy & Security, then Developer Mode. The iPhone restarts. If the option isn't there, connect the iPhone with Xcode open and look again.
5. **Install the app:**
   ```sh
   flutter run --release
   ```
   Choose the iPhone if it asks.
6. **If the iPhone says the developer isn't trusted:** Settings, then General, then VPN & Device Management. Tap your account, then **Trust**. Run step 5 again.

`--release` matters. The normal test version only opens while the Mac runs it, so it can't be opened from the home screen.

## Switch on the morning notification

In AshuOS on the iPhone: Profile, then Morning notification. Switch it on, allow notifications, and choose a time. "Try it in 10 seconds" shows what it looks like.

## Good to know

- **Every 7 days** an app signed with a free account stops opening. Connect the iPhone and run step 5 again. Don't delete the app first: deleting it deletes what's saved in it.
- **The iPhone starts empty.** What you saved on the Mac or in a browser stays there until syncing is built (phase K).
- Xcode writes your team's ID into `ios/Runner.xcodeproj/project.pbxproj`. Don't commit that change: this repository is public.

The 7-day limit is from [Apple's comparison of accounts](https://developer.apple.com/support/compare-memberships/). The steps follow [Flutter's iOS setup](https://docs.flutter.dev/platform-integration/ios/setup). They haven't been tried with this app yet.

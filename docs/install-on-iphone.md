# Put AshuOS on an iPhone

You need the Mac with this project, an iPhone and an Apple account. A free account is enough.

## The first time

1. **Pair the iPhone with the Mac.**
   - **With iOS 27 or later, no cable is needed.** Put both on the same Wi-Fi. In Xcode, open the Xcode menu, then Open Developer Tool, then Device Hub. Click **+**, choose **Pair Nearby Device…** and follow the steps.
   - **With an older version,** connect a cable once, unlock the iPhone and tap **Trust**. After that, Wi-Fi works.
2. **Switch on Developer Mode** on the iPhone: Settings, then Privacy & Security, then Developer Mode. The iPhone restarts. If the option isn't there, start pairing first.
3. **Add your Apple account to Xcode:** open Xcode, then Settings, then Accounts, and sign in.
4. **Say who signs the app.** Create the file `ios/Flutter/Signing.xcconfig` with one line, using your own team's ID:
   ```
   DEVELOPMENT_TEAM=XXXXXXXXXX
   ```
   The ID belongs to your Apple account, so Git ignores this file. Don't choose the team in Xcode instead: that writes the ID into a file that gets published.
5. **Install the app:**
   ```sh
   flutter run --release
   ```
   Choose the iPhone if it asks. The first time also registers the iPhone with your account.
6. **Trust yourself as the developer.** The first time, the app is installed but won't open. The iPhone says its device management settings don't allow apps from this developer. That's normal. On the iPhone: Settings, then General, then VPN & Device Management. Tap your account, then **Trust**. It needs the internet.

`--release` matters. The normal test version only opens while the Mac runs it, so it can't be opened from the home screen.

## Switch on the morning notification

In AshuOS on the iPhone, Home offers it: tap **Turn on**, then **Allow**, and choose a time. "Try it in 10 seconds" shows what it looks like. It's also in Profile, under Morning notification.

## Every 7 days

An app signed with a free account stops opening after 7 days. Then run step 5 again, with the iPhone unlocked and on the same Wi-Fi. Doing it earlier doesn't help: Xcode keeps using the old signing until it has run out. Don't delete the app first: deleting it deletes what's saved in it.

## Good to know

- **This worked** on 2026-12-14 with Xcode 27.2, an iPhone 16 and iOS 27.2.1, over Wi-Fi.
- **The iPhone starts empty.** What you saved on the Mac or in a browser stays there until syncing is built (phase K).
- **If it fails with "Your team has no devices",** you ran `flutter build ios`. Use `flutter run --release`, which registers the iPhone.

The 7-day limit is from [Apple's comparison of accounts](https://developer.apple.com/support/compare-memberships/), and pairing without a cable from [Apple's guide to Device Hub](https://developer.apple.com/documentation/xcode/managing-your-simulated-and-physical-devices-in-device-hub).

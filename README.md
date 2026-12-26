# Island Heat Music Group for iPhone

This project wraps [https://islandheatmusicgroup.com](https://islandheatmusicgroup.com) in a native iOS app. GitHub Actions builds an **unsigned** `IslandHeatMusicGroup.ipa`. You sign that IPA yourself and install it on your iPhone.

- Display name: **Island Heat**
- Bundle ID: `com.islandheatmusicgroup.app`
- Minimum iOS: 15.0
- Home screen icon: the Island Heat palm logo on charcoal `#0A0A0C`

## Build the IPA on GitHub

1. Create a new GitHub repository (public or private).
2. Upload the contents of this folder so `project.yml`, `Sources`, `Resources`, and `.github/workflows/build-ipa.yml` are at the repository root.
3. Open the repository **Actions** tab. If GitHub asks, enable workflows.
4. Select **Build Island Heat IPA**, then **Run workflow** on the `main` branch. A push to `main`, and a pull request targeting `main`, also start the build.
5. When the run finishes, open it and download the **IslandHeatMusicGroup.ipa** artifact. Unzip the artifact if GitHub wraps it, and keep `IslandHeatMusicGroup.ipa`.

The workflow uses a `macos-15-intel` runner with Xcode 16.4, installs XcodeGen, generates `IslandHeat.xcodeproj`, builds Release for `iphoneos` with code signing turned off, and zips `Payload/IslandHeat.app` into `IslandHeatMusicGroup.ipa`. The Intel macOS 15 runner is used because GitHub often cannot assign the arm64 `macos-15` label.

If a run is cancelled before any step starts, GitHub did not assign a hosted Mac runner. Re-run **Build Island Heat IPA** from the Actions tab.

## Sign and install

The IPA is unsigned, so it will not install until you sign it with your Apple ID or certificate.

- **SideStore / AltStore:** open the IPA in SideStore or AltStore on the iPhone and install it with your Apple ID.
- **Sideloadly:** connect the iPhone, drop `IslandHeatMusicGroup.ipa` into Sideloadly, sign in with your Apple ID, and install.
- **ESign / Feather:** import `IslandHeatMusicGroup.ipa`, sign it with your certificate, then install.

A free Apple ID signature usually lasts 7 days. Refresh it in the same app before it expires.

## What the app does

- Opens the live site full screen, with pull-to-refresh and swipe back/forward.
- Keeps login, cart, and admin sessions between launches.
- Lets the Beats player play audio with the silent switch on, including in the background.
- Keeps Island Heat and Stripe checkout inside the app. Mail, phone, Instagram, and TikTok open outside the app.
- Saves purchased beat downloads through the iOS share sheet (Files or AirDrop).
- Shows a dark loading screen and an offline screen with **Retry**.

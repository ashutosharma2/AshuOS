# ADR-001: Ship Inter inside the app

- Status: Accepted
- Date: 2026-12-03

## Scenario

AshuOS uses Inter everywhere. The font has to reach the app on iOS, macOS, Android, Windows and the web.

## Obstacle

Inter isn't part of any of those systems, so the app has to bring it along or download it. A downloaded font isn't there on a first launch without internet.

## Action

Put one font file in the app: `assets/fonts/Inter.ttf` (Inter 4.0, 877 KB), from the Google Fonts repository. It's a variable font, so the one file holds every weight. Its licence (SIL Open Font License) is in the app and shown under Profile, Licences.

Alternatives considered:

- **The `google_fonts` package, downloading at run time.** A smaller app, but it needs internet the first time, an extra package, and an extra permission on macOS.
- **`google_fonts` with the file included.** Works offline, but adds a package to do what Flutter already does.

## Result

- The app looks the same on the first launch, online or not.
- It's about 0.9 MB larger.
- Updating Inter means replacing the file by hand.

Revisit if the app's size becomes a problem; the file can be cut down to the characters it needs.

## Troubleshooting

- **Text was spaced too widely.** A text style that doesn't set its letter spacing inherits a wider value from Flutter's Material text. Every style now sets it, and a test checks one on screen.

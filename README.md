# AshuOS

**Big ambitions stay vague when nothing connects them to what I do each day.**

AshuOS is a personal life operating system: *build the life you envision.* It helps me choose what matters, turns ambitions into daily actions, shows how I'm developing, and keeps the experiences along the way. It's built for one person, and it's one Flutter app for iOS, macOS, Android, Windows and the web.

**[Read the project story](docs/project-story.md)**: the problems, decisions and fixes behind AshuOS, in SOART format.

## How it works

Planned. Everything follows one chain:

**Vision → Goals → Milestones → Projects and systems → Tasks → Progress → Reflection**

- **Plan:** decide what matters. AshuOS suggests, and I approve, change or reject.
- **Execute:** know what to do next.
- **Develop:** see progress across eight areas of life. There is no single life score, and a missed day is never punished.
- **Remember:** keep photos, places and moments, and look back on them.

## Status

| Phase | | |
|---|---|---|
| A Design foundation | ✅ | The app, Inter, colours, reusable parts, and five sections with navigation for phone, tablet and computer |
| B Application shell | ✅ | Sample content in all five sections, clearly marked. Nothing is saved yet |
| C Goals and tasks | ⏳ | Next: how goals and tasks link, then saving them on the device |
| D Daily planner | | Suggested priorities and a plan I approve |
| E Character stats | | Eight areas of development |
| F Contribution grid | | A year of real activity |
| G Recaps | | Daily, weekly, monthly |
| H Memories | | Photos, places, reflections |
| I Vision Board | | Inspiration, linked to goals |
| J Notifications | | Reminders I control |
| K Backend and polish | | Supabase, syncing, export |

## Architecture

Solid is built; dashed is planned. **[All diagrams](docs/architecture.md)**.

```mermaid
flowchart LR
    Main["main.dart"] --> App["app.dart<br/>theme, router"]
    App --> Shell["Navigation shell<br/>phone, tablet, computer"]
    Shell --> Home & Goals & Habits & Memories & Profile
    Profile --> Gallery["Design system"]
    Home & Goals & Habits & Memories & Profile --> Repos["Repositories"]
    Repos --> Sample["Sample content"]
    Repos -.-> Saved["Saved on the device"]

    class Saved planned
    classDef planned stroke-dasharray: 5 5
```

## Key decisions

| ADR | Decision | Why |
|---|---|---|
| [001](docs/adr/001-bundle-inter.md) | Ship Inter inside the app | It looks right on the first launch, with or without internet |
| [002](docs/adr/002-readable-colours.md) | Every text colour is readable on every surface | Two colours in the first palette were too faint for small text |
| [003](docs/adr/003-five-sections-three-layouts.md) | Five sections, three layouts | Thirteen sections don't fit a phone |

## Repository layout

| Path | Contents |
|---|---|
| `lib/core/` | Design tokens and theme, reusable parts, router, navigation shell |
| `lib/features/` | One folder per section, each with its rules (`domain`), content (`data`) and screens (`presentation`) |
| `lib/shared/` | Things several sections use: life areas, dates, small widgets |
| `assets/fonts/` | Inter and its licence |
| `test/` | Tests for colours, text, parts, navigation, layout, rules and screens |
| `ios/`, `macos/`, `android/`, `windows/`, `web/` | The platform projects |
| `docs/` | [Project story](docs/project-story.md), [decisions](docs/adr/), [diagrams](docs/architecture.md) |
| `LOG.md`, `NEXT.md`, `BACKLOG.md` | Build log, the next task, everything waiting |

## Running locally

You need Flutter 3.50 (Dart 3.14).

```sh
flutter pub get
flutter run -d chrome    # in the browser
flutter run -d macos     # as a Mac app
flutter build ios --simulator
```

Running on the iOS Simulator also needs an iOS runtime, installed from Xcode, Settings, Components.

```sh
dart format lib test
flutter analyze
flutter test
```

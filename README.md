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
| B Application shell | ✅ | All five sections. Memories and Profile still show sample content, clearly marked |
| C Goals and tasks | ⏳ | Built: goals, milestones, projects and tasks, systems that run on habits, a month habit tracker across every area of life, numbers such as weight with a graph and a target, the year at a glance with a theme for each month, all saved on the device, and a history of what was finished |
| D Daily planner | ⏳ | Built: Home says where to start, lists today's habits with their steps, and suggests up to three things a day, with reasons. What's left can move to tomorrow in one tap. One notification each morning brings it, on iPhone and Mac. It arrives on a real iPhone. A new goal gets a suggested plan from an AI, with my own key, including a routine of habits. Next: the first real plans |
| E Character stats | | Eight areas of development |
| F Contribution grid | | A year of real activity |
| G Recaps | | Daily, weekly, monthly |
| H Memories | | Photos, places, reflections |
| I Vision board | ⏳ | Built: photos and notes to arrange freely, linked to goals, with one a day on Home. Photos stay on the device. Waiting: links, collections, then a look at Pinterest |
| J Notifications | | Reminders I control |
| K Backend and polish | | Supabase, syncing, export |

## Architecture

Solid is built; dashed is planned. **[All diagrams](docs/architecture.md)**.

```mermaid
flowchart LR
    Main["main.dart"] --> App["app.dart<br/>theme, router"]
    App --> Shell["Navigation shell<br/>phone, tablet, computer"]
    Shell --> Home & Goals & Habits & Memories & Profile
    Profile --> Gallery["Design system"] & History
    Home & Goals & Habits & Memories & Profile & History --> Repos["Repositories"]
    Repos --> Saved[("Saved on the device<br/>goals, projects, systems,<br/>habits, tasks, numbers,<br/>vision board, history")]
    Repos --> Sample["Sample content<br/>memories, stats"]
    Repos -.-> Supabase[("Supabase, phase K")]

    class Supabase planned
    classDef planned stroke-dasharray: 5 5
```

## Key decisions

| ADR | Decision | Why |
|---|---|---|
| [001](docs/adr/001-bundle-inter.md) | Ship Inter inside the app | It looks right on the first launch, with or without internet |
| [002](docs/adr/002-readable-colours.md) | Every text colour is readable on every surface | Two colours in the first palette were too faint for small text |
| [003](docs/adr/003-five-sections-three-layouts.md) | Five sections, three layouts | Thirteen sections don't fit a phone |
| [004](docs/adr/004-how-goals-and-tasks-link.md) | A task belongs to one goal at most | Nothing is counted twice |
| [005](docs/adr/005-save-on-the-device.md) | Save on the device with sembast | Works on all five platforms, and never throws saved records away |
| [006](docs/adr/006-one-entry-per-finished-thing.md) | The history keeps one entry per finished thing | Nothing is counted twice, and deleting a task doesn't change the past |
| [007](docs/adr/007-projects-and-systems.md) | Projects end, systems keep going, and habits can sit inside systems | Every task has one clear way up to a goal |
| [008](docs/adr/008-the-morning-plan.md) | Up to three suggestions a day, each with a reason | Says what to do without deciding for me, and deadlines can't crowd out long-term goals |
| [009](docs/adr/009-the-morning-notification.md) | The device sends one notification each morning, prepared ahead | Works with the app closed, without a server, and never nags |
| [010](docs/adr/010-plans-for-goals.md) | An AI suggests a plan for each goal, with my own key | Plain rules can't plan every goal, and only the goal itself is sent |
| [011](docs/adr/011-systems-run-on-habits.md) | A system runs on habits, and every habit has a place in one month grid | A system keeps going each week, and a missed day is never punished |
| [012](docs/adr/012-vision-board-and-year.md) | The vision board and the year are for looking, and photos stay on the device | A picture is inspiration, not progress, and photos are private |
| [013](docs/adr/013-numbers-to-follow.md) | A number is followed over time, and never counts as progress | One day says little, and effort isn't counted twice |

## Repository layout

| Path | Contents |
|---|---|
| `lib/core/` | Design tokens and theme, reusable parts, saving, router, navigation shell |
| `lib/features/` | One folder per section, plus tasks, projects and systems (`efforts`), the daily plan, goal plans (`planner`), the morning notification, the vision board, the year, numbers, and history. Each has its rules (`domain`), content (`data`) and screens (`presentation`) |
| `lib/shared/` | Things several sections use: life areas, dates, small widgets |
| `assets/fonts/` | Inter and its licence |
| `test/` | Tests for colours, text, parts, saving, navigation, layout, rules and screens |
| `ios/`, `macos/`, `android/`, `windows/`, `web/` | The platform projects |
| `docs/` | [Project story](docs/project-story.md), [decisions](docs/adr/), [diagrams](docs/architecture.md) |
| `LOG.md`, `NEXT.md`, `BACKLOG.md` | Build log, the next task, everything waiting |

## Running locally

You need Flutter 3.50 (Dart 3.14).

```sh
flutter pub get
flutter run -d macos     # as a Mac app
flutter run -d chrome --web-port 8787    # in the browser
flutter build ios --simulator
```

A browser keeps what you save separately for each address, so use the same port every time. To keep real records, use the Mac app: the Chrome window that Flutter opens is for testing.

**On an iPhone:** follow [Put AshuOS on an iPhone](docs/install-on-iphone.md).

Running on the iOS Simulator also needs an iOS runtime, installed from Xcode, Settings, Components.

```sh
dart format lib test
flutter analyze
flutter test
```

# AshuOS architecture diagrams

## Summary (SOART)

- **Scenario:** AshuOS turns a personal vision into goals, systems and daily actions, and tracks the progress they create, in one Flutter app for mobile, desktop and web.
- **Obstacle:** goals, systems, habits, tasks, numbers and the vision board are real and saved, while memories and stats still show sample content. The two must never mix.
- **Action:** one diagram per view of the system, drawn from the code as it is. Solid lines and boxes are built; dashed ones are planned.
- **Result:** the app's parts, the chain and the data flow.
- **Troubleshooting:** the diagrams are only useful while they're accurate, so they're updated at the end of every phase, alongside the README.

**Contents**

1. [App structure](#1-app-structure)
2. [The chain](#2-the-chain)
3. [Data flow](#3-data-flow)
4. [The morning plan](#4-the-morning-plan)
5. [A plan for a goal](#5-a-plan-for-a-goal)

---

## 1. App structure

Every widget takes its colours, text styles, spacing and timings from the tokens. The shell picks its layout from the window's width.

```mermaid
flowchart TB
    Main["main.dart"] --> App["app.dart"]
    App --> Router["Router (GoRouter)"]
    App --> Theme["Theme"]
    Tokens["Design tokens<br/>colours, text, spacing, breakpoints"] --> Theme
    Tokens --> Parts["Reusable parts"]
    Router --> Shell["Navigation shell"]
    Shell --> Screens["Home, All tasks, Goals, Projects and systems,<br/>Vision board, Year, Habits, Numbers, Memories, Profile, History, Design system"]
    Parts --> Screens
    Clock["Clock (Riverpod)"] --> Screens
```

## 2. The chain

The order comes from the product spec, and the links from [ADR-004](adr/004-how-goals-and-tasks-link.md), [ADR-007](adr/007-projects-and-systems.md) and [ADR-011](adr/011-systems-run-on-habits.md). A task belongs to one goal at most, and to one project or system at most. A habit belongs to one system at most, and a system runs on its habits. Finished milestones move a goal's progress; finished tasks and habits don't. A picture or note on the vision board ([ADR-012](adr/012-vision-board-and-year.md)) and a number ([ADR-013](adr/013-numbers-to-follow.md)) belong to one goal at most, and never move its progress.

```mermaid
flowchart LR
    Why["Why it matters<br/>(words on the goal)"] --> Goals --> Milestones --> Tasks
    Goals --> Tasks
    Milestones -- "finished ones" --> Progress["Goal progress"]
    Vision["Vision board<br/>(photos and notes)"] -- "inspiration only,<br/>never progress" --> Goals
    Numbers["Numbers<br/>(a value a day, a target)"] -- "shown beside it,<br/>never progress" --> Goals
    Goals --> Work["Projects and systems"] --> Tasks
    Work --> Habits["Habits<br/>(days, steps, small version)"]
    Progress -.-> Reflection
    Reflection -. "adjust" .-> Goals

    class Reflection planned
    classDef planned stroke-dasharray: 5 5
```

## 3. Data flow

Each screen asks a repository for its content. Goals, projects, systems, habits, tasks, numbers, the vision board and month themes are saved on the device ([ADR-005](adr/005-save-on-the-device.md)). Photos are kept beside the records, not in them ([ADR-012](adr/012-vision-board-and-year.md)). Memories and stats are still invented sample content, kept only while the app is open.

Changes run one at a time, and a screen updates only after the change is saved.

Finishing a task, milestone, project or goal saves one entry in the history, in the same step as the change ([ADR-006](adr/006-one-entry-per-finished-thing.md)). A habit saves one entry for each day it was done. The activity grid, stats and recaps will all read that one list, so nothing is counted twice.

```mermaid
flowchart LR
    Screens --> Logic["App logic (Riverpod)"] --> Repos["Repositories"]
    Repos -- "goals, projects, systems, habits,<br/>tasks, numbers, board, history" --> Device[("Saved on the device<br/>(sembast)")]
    Picker["The system's<br/>photo picker"] -- "only what I pick" --> Photos[("Photos, in the app's<br/>private folder")]
    Photos --> Screens
    Repos -- "memories, stats" --> Sample["Sample content"]
    Repos -.-> Supabase[("Supabase, phase K")]
    Device -- "finished things" --> History
    History --> Screen["History screen"] & Year["Year at a glance"]
    History -.-> Grid["Activity grid"] & Stats["Character stats"] & Recaps

    class Supabase,Grid,Stats,Recaps planned
    classDef planned stroke-dasharray: 5 5
```

## 4. The morning plan

Plain rules pick what to suggest ([ADR-008](adr/008-the-morning-plan.md)). Nothing is planned until a suggestion is accepted. The same rules write the morning notification ([ADR-009](adr/009-the-morning-notification.md)), which the iPhone or Mac sends with the app closed.

```mermaid
flowchart LR
    Day["A new day, or the app<br/>comes to the front"] --> Rules
    Records["Tasks, goals, projects,<br/>habits, history"] --> Rules["Plan rules"]
    Skips["Skipped today"] --> Rules
    Rules --> Brief["The day in two lines"]
    Rules --> Routines["Today's habits,<br/>with their steps"]
    Rules --> Suggest["Up to three suggestions,<br/>with reasons"]
    Suggest -- "add to today" --> Records
    Suggest -- "not today" --> Skips
    Rest["Move the rest<br/>to tomorrow"] -- "new day for each task" --> Records
    Rest -- "nothing else today" --> Skips
    Rules -- "the next seven mornings" --> Notice["Morning notifications,<br/>kept by the device"]
    Calendar["Calendar, with permission"] -.-> Rules

    class Calendar planned
    classDef planned stroke-dasharray: 5 5
```

## 5. A plan for a goal

The only part of AshuOS that uses the internet ([ADR-010](adr/010-plans-for-goals.md)).

```mermaid
flowchart LR
    Goal["A new goal"] -- "title, reason, area" --> AI(["AI service"])
    Key["My key<br/>(Keychain)"] --> AI
    AI --> Check["Check the answer"]
    Check -- "makes sense" --> Choose["I choose what to keep"]
    Check -- "does not" --> Again["Say so, and offer to try again"]
    Choose -- "all together" --> Saved[("Milestones, a system<br/>with its habits, first tasks")]
    System["A system without habits"] -- "suggest a routine:<br/>its goal's title, reason, area" --> AI
```

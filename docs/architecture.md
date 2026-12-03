# AshuOS architecture diagrams

## Summary (SOART)

- **Scenario:** AshuOS turns a personal vision into goals, systems and daily actions, and tracks the progress they create, in one Flutter app for mobile, desktop and web.
- **Obstacle:** goals and tasks are real and saved, while habits, memories and stats still show sample content. The two must never mix.
- **Action:** one diagram per view of the system, drawn from the code as it is. Solid lines and boxes are built; dashed ones are planned.
- **Result:** the app's parts, the chain and the data flow.
- **Troubleshooting:** the diagrams are only useful while they're accurate, so they're updated at the end of every phase, alongside the README.

**Contents**

1. [App structure](#1-app-structure)
2. [The chain](#2-the-chain)
3. [Data flow](#3-data-flow)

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
    Shell --> Screens["Home, Goals, Habits,<br/>Memories, Profile, Design system"]
    Parts --> Screens
    Clock["Clock (Riverpod)"] --> Screens
```

## 2. The chain

The order comes from the product spec, and the links from [ADR-004](adr/004-how-goals-and-tasks-link.md). A task belongs to one goal at most. Finished milestones move a goal's progress; finished tasks don't.

```mermaid
flowchart LR
    Why["Why it matters<br/>(words on the goal)"] --> Goals --> Milestones --> Tasks
    Goals --> Tasks
    Milestones -- "finished ones" --> Progress["Goal progress"]
    Vision["Vision items"] -.-> Goals
    Goals -.-> Work["Projects and systems"] -.-> Tasks
    Progress -.-> Reflection
    Reflection -. "adjust" .-> Goals
    Image["Vision Board image"] -. "inspiration only,<br/>never progress" .-> Vision

    class Vision,Work,Reflection,Image planned
    classDef planned stroke-dasharray: 5 5
```

## 3. Data flow

Each screen asks a repository for its content. Goals and tasks are saved on the device ([ADR-005](adr/005-save-on-the-device.md)). Habits, memories and stats are still invented sample content, kept only while the app is open.

Changes run one at a time, and a screen updates only after the change is saved.

Planned: every meaningful action becomes one event. The activity grid, stats and recaps all read the same events, so nothing is counted twice.

```mermaid
flowchart LR
    Screens --> Logic["App logic (Riverpod)"] --> Repos["Repositories"]
    Repos -- "goals, tasks" --> Device[("Saved on the device<br/>(sembast)")]
    Repos -- "habits, memories, stats" --> Sample["Sample content"]
    Repos -.-> Supabase[("Supabase, phase K")]
    Logic -. "records" .-> Events["Event history"]
    Events -.-> Grid["Activity grid"] & Stats["Character stats"] & Recaps

    class Supabase,Events,Grid,Stats,Recaps planned
    classDef planned stroke-dasharray: 5 5
```

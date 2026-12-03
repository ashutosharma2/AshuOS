# AshuOS architecture diagrams

## Summary (SOART)

- **Scenario:** AshuOS turns a personal vision into goals, systems and daily actions, and tracks the progress they create, in one Flutter app for mobile, desktop and web.
- **Obstacle:** the navigation and design are built, but the content is sample content and nothing is saved yet, and how goals, tasks and progress link is still open.
- **Action:** one diagram per view of the system, drawn from the code as it is. Solid lines and boxes are built; dashed ones are planned.
- **Result:** the app's parts, the planned chain and the data flow.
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

The order comes from the product spec. How the pieces link is decided at the start of phase C.

```mermaid
flowchart LR
    Vision -.-> Goals -.-> Milestones -.-> Work["Projects and systems"] -.-> Tasks -.-> Progress -.-> Reflection
    Reflection -. "adjust" .-> Goals
    Image["Vision Board image"] -. "inspiration only,<br/>never progress" .-> Vision

    class Vision,Goals,Milestones,Work,Tasks,Progress,Reflection,Image planned
    classDef planned stroke-dasharray: 5 5
```

## 3. Data flow

Each screen asks a repository for its content. Today that's invented sample content, kept only while the app is open. Swapping in saved data later doesn't change the screens.

Planned: every meaningful action becomes one event. The activity grid, stats and recaps all read the same events, so nothing is counted twice.

```mermaid
flowchart LR
    Screens --> Logic["App logic (Riverpod)"] --> Repos["Repositories"]
    Repos --> Sample["Sample content"]
    Repos -.-> Device["Saved on the device"]
    Repos -.-> Supabase[("Supabase, phase K")]
    Logic -. "records" .-> Events["Event history"]
    Events -.-> Grid["Activity grid"] & Stats["Character stats"] & Recaps

    class Device,Supabase,Events,Grid,Stats,Recaps planned
    classDef planned stroke-dasharray: 5 5
```

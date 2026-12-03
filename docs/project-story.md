# AshuOS: the project story (SOART)

Scenario, Obstacle, Action, Result, Troubleshooting. This is how AshuOS was planned and built, the decisions behind it, and what went wrong along the way. The detailed reasoning for each decision is in the [ADRs](adr/).

**Status:** in progress. Phases A and B are built: the app opens with five sections of sample content. Phase C, real goals and tasks, is next.

---

## S: Scenario

**Big ambitions stay vague when nothing connects them to what I do each day.**

I want one place that helps me choose what matters, know what to do next, see how I'm developing, and remember the life I'm building. It should suggest and let me decide, and it should never become another source of pressure. It's for me alone: not a product to sell and not a social network.

Two constraints shape it:

- **One codebase for every screen.** It has to work on a phone, a laptop and the web, with layouts designed for each, not a desktop squeezed onto a phone.
- **I'm new to programming and to Flutter.** I need to be able to explain every decision, so each non-obvious one gets an ADR.

## O: Obstacles

1. **Thirteen sections don't fit a phone.** The first plan had too many places to look.
2. **The first palette had text that was too faint.** Two colours missed the contrast small text needs.
3. **The new roadmap needs real records before it saves any.** The activity grid and recaps come long before saved data. The options are in the [backlog](../BACKLOG.md).

## A: Actions

### 1. Set up the documentation before the code

- Checked the toolchain: Flutter 3.50.0 and Dart 3.14.0.
- Created the repository with a README, this story, architecture diagrams, a folder for ADRs, a build log, a next-task file, a backlog and a pull request template, so every decision gets written down as it's made.

### 2. Settled the visual design and the build order

- Chose the Emerald edition: a deep green-black dark theme with emerald as the only accent, Inter for type, a 4 px spacing scale, a named component library and a cinematic, photo-led Vision Board.
- Reordered the build so every screen is made on sample data first (phases A–E: design foundation, app shell, core experience, hobbies, other modules), with the Supabase backend after that.

### 3. Rebuilt the plan around a clearer product

- Moved from thirteen sections to five, and from phases A to E to phases A to K.
- Compared the new spec with the old plan and wrote down where they disagree. The academics, finance, career and hobby trackers are parked, not dropped.

### 4. Built the design foundation

- Shipped Inter inside the app ([ADR-001](adr/001-bundle-inter.md)), made every text colour readable ([ADR-002](adr/002-readable-colours.md)), and built navigation for phone, tablet and computer ([ADR-003](adr/003-five-sections-three-layouts.md)).
- Put every colour, text style and part on one screen, to check them by eye.

### 5. Filled the five sections with sample content

- Put invented content behind a repository for each section, so saved data can replace it without touching the screens.
- Marked every section as sample, so it's never mistaken for real progress. Nothing personal is in it.
- Made the parts that can work already work: ticking tasks and habits, opening a goal, searching memories. Changes last until the app closes.

## R: Results

- The app runs in the browser, and the macOS and iOS simulator versions build.
- 108 tests pass, covering contrast, Inter, the parts, navigation, touch sizes, screen readers, the rules behind each section, and its loading, empty, error and normal states. Five deliberate breaks were each caught.
- Not checked yet: running on an iPhone or its simulator, Android, and Windows.

## T: Troubleshooting

- **The sidebar floated in the middle of the window.** It was only as tall as its contents. Fixed by stretching it. Lesson: look at the running app, because every test was passing.
- **Small text was spaced too widely.** Text styles without a letter spacing inherited one. Fixed by setting it on every style.
- **The outline of text fields was too faint.** A contrast test caught it before anyone saw it.
- **The iOS Simulator can't run here yet.** Xcode has the iOS tools but no simulator runtime. The app still builds for it.

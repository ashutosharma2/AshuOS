# AshuOS: the project story (SOART)

Scenario, Obstacle, Action, Result, Troubleshooting. This is how AshuOS was planned and built, the decisions behind it, and what went wrong along the way. The detailed reasoning for each decision is in the [ADRs](adr/).

**Status:** in progress. Phases A and B are built, and phase C has started: goals, milestones, projects, systems, habits and tasks are real and saved on the device, with a history of what was finished. Systems run on habits, and a month grid tracks every habit across every area of life. Home suggests what to do each day, with reasons, and one notification brings it each morning. It opens on a real iPhone; a real morning there is next.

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
3. **The new roadmap needed real records before it saved any.** The activity grid and recaps came long before saved data. Settled by saving from phase C.
4. **Real records can be lost.** The package first on the list isn't meant for important data, and the one chosen deletes a damaged file by default.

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

### 6. Made goals and tasks real

- Decided how the pieces link: a task belongs to one goal at most, and only finished milestones move a goal ([ADR-004](adr/004-how-goals-and-tasks-link.md)).
- Saved everything on the device with a small database, set up so that a damaged file is never replaced by an empty one ([ADR-005](adr/005-save-on-the-device.md)).
- Took the sample content out of Home and Goals, so it can't mix with real records. The focus and schedule return with the planner in phase D, and memories return to Home in phase H.

### 7. Started one history

- Gave every finished task, milestone and goal one entry in a history that the grid, stats and recaps will share ([ADR-006](adr/006-one-entry-per-finished-thing.md)). Undoing takes the entry out. Deleting doesn't.
- Filled in everything finished before the history existed.
- Added a History screen, day by day, where a mistake can be taken out.

### 8. Added projects and systems

- Gave them one difference that matters: a project ends and a system doesn't ([ADR-007](adr/007-projects-and-systems.md)). Habits will sit inside systems.
- Kept the links honest: a task in a project always has the project's goal.

### 9. Changed the order of the plan

- The app waited to be opened. It should come to me in the morning with what to do that day, so the daily plan and one morning notification moved ahead of habits, stats and the grid.

### 10. Made Home say what to do

- Wrote plain rules that pick up to three things a day and say why ([ADR-008](adr/008-the-morning-plan.md)). I accept or skip each one.
- Kept one place for a goal that's been quiet, so deadlines can't take every day.
- Made the day change by itself, also after the computer slept through midnight.

### 11. Let it come to me in the morning

- One notification a day at a time I choose, saying where to start ([ADR-009](adr/009-the-morning-notification.md)). The iPhone or Mac sends it with the app closed, and no server is involved.
- Prepared seven mornings ahead, each with that day's plan, and kept up to date as the plan changes.
- Wrote down how to [put the app on an iPhone](install-on-iphone.md).

### 12. Let a goal plan itself

- A new goal gets milestones, a routine and its first tasks from an AI, and I choose what to keep ([ADR-010](adr/010-plans-for-goals.md)).
- Tested the free AI on Apple devices first. It planned the wrong exam, so it lost.
- Kept it private: my own key in the Keychain, and only the goal itself is sent.

### 13. Made systems keep going

- A system made by a plan was only a list of one-time tasks, so it stopped once they were done. Now a system runs on habits: which days, how long, what to do each time, and a small version for hard days ([ADR-011](adr/011-systems-run-on-habits.md)).
- Home and the morning notification list today's habits with their steps. A missed day is never counted against me.
- Plans now suggest a routine of habits, and a system without one can ask for it.
- Added a month grid like my paper tracker: days down the side, every habit across, grouped by area of life.

### 14. Showed what it's for, and the year from above

- A vision board of photos and notes, arranged by hand and linked to goals. One of them is on Home each day. It never counts as progress, and photos stay on the device ([ADR-012](adr/012-vision-board-and-year.md)).
- The whole year on one page, drawn from goals, projects and what was finished, with a theme for each month.
- Numbers such as weight, with a graph, a seven-day average and a target ([ADR-013](adr/013-numbers-to-follow.md)).
- One tap moves what's left of today to tomorrow. Nothing else is suggested that day.
- The ideas came from a year planner and an open dashboard I liked. Streaks and a countdown of the day were left out on purpose: a missed day is never counted against me.

## R: Results

- Goals and tasks are still there after a page reload in the browser. On macOS the saving code kept its records through three abrupt stops. The iOS simulator version builds.
- Finishing, undoing, correcting and deleting leave the history right. Checked in the browser too, including data saved before the history existed.
- The real notification calls work on macOS: seven mornings prepared, replaced and cleared. On an iPhone 16, a test notification arrived.
- Saving works on the iPhone: a test file was still right after closing and opening the app.
- The AI made good plans for two different goals on the iPhone, in 5 to 7 seconds and for 1 to 2 US cents each.
- 423 tests pass, covering contrast, Inter, the parts, navigation, touch sizes, screen readers, the rules behind each section, its loading, empty, error and normal states, saving, restarting, damaged files, and the history. After each step the new code is broken on purpose to check the tests: twelve breaks for saving, fourteen for the history, fourteen for projects and systems, and eighteen for the morning plan were all caught. Of sixteen for the notification, two were missed at first, one of sixteen for goal plans, three of eighteen for habits, and two of twenty-seven for the vision board, the year, numbers and moving tasks. All eight now have tests.
- The app is installed and opens on an iPhone 16. Its screens haven't been checked there, and no real morning has come yet.
- Not checked yet: Android and Windows.

## T: Troubleshooting

- **The sidebar floated in the middle of the window.** It was only as tall as its contents. Fixed by stretching it. Lesson: look at the running app, because every test was passing.
- **Small text was spaced too widely.** Text styles without a letter spacing inherited one. Fixed by setting it on every style.
- **The outline of text fields was too faint.** A contrast test caught it before anyone saw it.
- **A form left the navigation uncovered.** You could switch section with a half-filled form open. Found by looking at a picture of the form; a test now checks it.
- **Editing a task could remove its goal.** It happened when the goals hadn't loaded. Found by rereading the form; a test now checks it.
- **The first iPhone build failed with "Your team has no devices".** A plain build doesn't register the iPhone with the account. Installing straight to the phone does.
- **Xcode wants the team's ID in a file that gets published.** It now lives in a file Git ignores.
- **The first notification never arrived on the iPhone.** Asking the phone showed it had never been switched on, because the switch was hidden in Profile. Home now offers it. Lesson: ask the device before reading more code.
- **The first real plan was good, and the app threw it away.** One name was too long for a check. It now shortens names, and errors show their code.
- **A system made by a plan was just a to-do list.** Once its tasks were ticked, it had nothing left to do. Systems now run on habits with days and steps.
- **A chosen photo still said where it was taken.** The photo picker copies that along, whatever its option says. Found by reading its code. AshuOS now removes it before saving.
- **"Undo" couldn't be read.** It was dark green on dark green, and every test was passing. Found by looking at a picture of the page; a test now checks its contrast.
- **Installing again didn't renew the seven days.** A new build still carried the old signing, with the same last day. Found by reading the date inside the app. It only renews once the old one has run out.
- **The iOS Simulator can't run here yet.** Xcode has the iOS tools but no simulator runtime. The app still builds for it.

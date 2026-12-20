# Backlog

Work in order. A phase starts when the one before it works and is tested.

## Questions to settle

- [x] **Saving on the device.** Settled: from phase C, with sembast (ADR-005)
- [x] **Habits.** Settled: built in phase C, and a system runs on its habits (ADR-011)
- [ ] **Memories** (H) come after recaps (G), which use them. Suggested: swap them
- [ ] **Earlier modules.** The academics, finance and career trackers and the five hobby pages aren't in the new spec. Parked under Later, not dropped
- [ ] **Stat weights.** The example adds up to 100% without Financial Literacy. Decide what it starts with
- [ ] **Discipline** overlaps with every other stat. Decide how one action counts towards it without being counted twice
- [ ] **Public or private.** The app is personal and the repository is public. Sample data must stay invented either way

## A Design foundation
- [x] Create the app for iOS, macOS, Android, Windows and the web
- [x] Inter inside the app (ADR-001)
- [x] Colours, text styles, spacing, radii and timings; readable contrast (ADR-002)
- [x] Screen widths and icons (ADR-003)
- [x] Buttons, fields, cards, filters, progress, dialogs, sheets, and empty, loading and error states
- [x] Five sections with navigation for phone, tablet and computer
- [ ] App icon (still Flutter's default)

## B Application shell
- [x] Home, Goals, Habits, Memories and Profile with invented sample data, clearly marked as sample
- [x] Right-hand panel on wide screens, where it helps (Home)
- [ ] Keyboard shortcuts for moving between sections
- [ ] Dates in the reader's own format (they use the American order for now)

## C Goals and tasks
- [x] Decide how goals, milestones and tasks link (ADR-004)
- [x] Save on the device (ADR-005)
- [x] Goals and milestones: create, edit, finish, delete
- [x] Tasks: create, edit, complete, delete, filter by area and by done
- [x] One history that the grid, stats and recaps will all read, with no double counting and a way to correct mistakes (ADR-006)
- [ ] Correct the day something was finished, such as ticking yesterday's task this morning
- [x] Projects and systems: create, edit, finish or stop, delete, with tasks (ADR-007)
- [x] Habits: days, how long, steps for each time, a small version for hard days, inside a system or on their own; ticked on Home, on the habit and in a month grid by area of life (ADR-011)
- [x] Numbers to track, such as weight, with a graph and a target (ADR-013)
- [ ] A reminder for each habit, at its own time
- [x] Vision items: photos and notes, linked to goals (ADR-012)
- [x] The year at a glance, and a page and theme for each month (ADR-012)
- [ ] Trips, birthdays and other dates on the year
- [ ] Goals: importance. Milestones: target dates and their own order
- [x] Tasks: move the rest of today to tomorrow, with undo
- [ ] Tasks: cancel, deadlines, and which must come first
- [x] Refresh Today when the app stays open past midnight

## D Daily planner (moved ahead of the rest of C)
- [x] The morning plan: up to three suggestions for today, why each one, and a tap to accept or skip (ADR-008)
- [x] When a goal has no task to do next, ask for the first small step
- [x] A suggested plan for each new goal: milestones, a system, first tasks (ADR-010)
- [ ] Suggest the next tasks when a goal's first ones are done
- [ ] Consider the target date in a plan (it would have to be sent)
- [x] A notification at a chosen wake-up time with today's plan, on iPhone and Mac. Off until switched on, and it can hide details on the lock screen (ADR-009)
- [ ] Running on a real iPhone, with the notification seen arriving
- [ ] The same on Android and Windows
- [ ] Later: read the calendar, with permission, so the plan fits the day
- [ ] Today's focus, suggested priorities and order, task estimates
- [ ] Approve, edit or reject every suggestion
- [ ] End-of-day review; what to do with tasks that keep slipping

## E Character stats
- [ ] Eight stats with sub-skills and history; priority kept separate from development

## F Contribution grid
- [ ] A year of activity, with filters and a detail for each day; a small version on Home

## G Recaps
- [ ] Daily, weekly and monthly, from real records only

## H Memories
- [ ] Create, photos, timeline, gallery, search, collections

## I Vision Board
- [x] Photos and notes to arrange freely, full screen, goal connections (ADR-012)
- [ ] Links and collections; then look into Pinterest
- [ ] Android: get a photo back when the system closed the app during the choice

## J Notifications
- [ ] Preferences, quiet hours and limits; on-device reminders first

## K Backend and polish
- [ ] Supabase sign-in, saved data, syncing, export and deletion, platform polish

## Later
- [ ] A 3D character whose build changes with recorded progress (parked). He changes only from real records, and never gets worse for a missed day
- [ ] Academics, finance, career and hobby trackers from the earlier plan
- [ ] Year in review
- [ ] Checks on every pull request

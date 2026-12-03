# Backlog

Work in order. A phase starts when the one before it works and is tested.

## Questions to settle

- [ ] **Saving on the device.** The roadmap adds saved data in phase K, but the activity grid (F) and recaps (G) need real records. Suggested: save on the device from the start of phase C
- [ ] **Habits** are a main section but belong to no phase. Suggested: phase C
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
- [ ] Home, Goals, Habits, Memories and Profile with invented sample data, clearly marked as sample
- [ ] Right-hand panel on wide screens, where it helps
- [ ] Keyboard shortcuts for moving between sections

## C Goals and tasks
- [ ] Decide how vision, goals, milestones, projects, systems and tasks link (its own ADR)
- [ ] One history of events that the grid, stats and recaps all read, with no double counting and a way to correct mistakes
- [ ] Life areas, vision items, goals, milestones, projects, systems
- [ ] Tasks: create, edit, complete, postpone, filter

## D Daily planner
- [ ] Today's focus, suggested priorities and order, task estimates
- [ ] Approve, edit or reject every suggestion
- [ ] End-of-day review; what to do with tasks that keep slipping

## E Character stats
- [ ] Eight stats with sub-skills and history; priority kept separate from development
- [ ] A character whose look changes with recorded progress. Decide first: what he looks like, which records change what, and whether he is drawn in Rive or in Flutter. He changes only from real records, and never gets worse for a missed day

## F Contribution grid
- [ ] A year of activity, with filters and a detail for each day; a small version on Home

## G Recaps
- [ ] Daily, weekly and monthly, from real records only

## H Memories
- [ ] Create, photos, timeline, gallery, search, collections

## I Vision Board
- [ ] Image layout, uploads, links, collections, notes, goal connections; then look into Pinterest

## J Notifications
- [ ] Preferences, quiet hours and limits; on-device reminders first

## K Backend and polish
- [ ] Supabase sign-in, saved data, syncing, export and deletion, platform polish

## Later
- [ ] Academics, finance, career and hobby trackers from the earlier plan
- [ ] Year in review
- [ ] Checks on every pull request

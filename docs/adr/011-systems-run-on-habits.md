# ADR-011: A system runs on habits, and every habit has a place in one month grid

- Status: Proposed
- Date: 2026-12-15

## Scenario

A system is meant to keep going, like gym training or evening study. But a system made by a goal plan was only a list of one-time tasks: once they were ticked, the system had nothing left to do. I also keep a habit tracker on paper, with the days down the side, a column for each habit, and a mark for each day I did it, across every area of my life.

## Obstacle

- A habit has to know which days it's for, without turning a missed day into a failure. The spec says a missed day is never punished.
- Days and "how often" pull apart. If I go to the gym on Tuesday instead of Monday, Wednesday shouldn't still ask for the gym as if the week were behind.
- The history keeps one entry per finished thing ([ADR-006](006-one-entry-per-finished-thing.md)), but a habit is done again and again.
- Plans from the AI now have to describe a routine, and their answers can't be trusted ([ADR-010](010-plans-for-goals.md)).
- Systems made before this have tasks and no habits.

## Action

| Piece | Rule |
|---|---|
| Habit | A title, the days of the week it's for, how long it takes (optional), what I do each time (up to six steps), a small version for hard days, an area of life, and one system at most |
| Due | On a planned day, until the week's target is met. The target is the number of planned days. A day off the plan still counts |
| Ticking | Once per day. Today's tick keeps the time. An earlier day counts at noon. Days still to come can't be ticked |
| History | One entry per habit per day, under the system's goal. Unticking takes it out again |
| Home and the notification | Today's habits appear under Routines, with their steps, and in the morning message. They use up room from the three suggestions. Habits of a stopped system or a finished goal rest |
| System | Its routine is its habits. It says how many it has done this week, counting each habit at most up to its target. Deleting a system deletes its habits, and the history keeps the days they were done |
| Task | One-time work only. A plan no longer puts tasks inside the system |
| Plan | The AI's system has one to four habits, each with days, 5 to 240 minutes, steps and a small version of five minutes or less. Every one is checked, as before |
| A system without habits | It offers "Suggest a routine", which asks for a plan and keeps only the habits for that system |
| Month grid | Habits, then Month: the days down the side and every habit across, grouped by area of life. A large circle is a planned day. Earlier days can be ticked; days still to come are locked. A total for each habit at the bottom |

Alternatives considered:

- **A repeating task.** Simpler, but it has no steps or week count, and the history would fill with copies.
- **Streaks.** Some people like them, but one missed day wipes out weeks, and the spec says a missed day is never punished.
- **Only "three times a week", without days.** Flexible, but the morning plan wouldn't know which morning to suggest it.
- **One grid per area of life.** Shorter, but the paper tracker works because everything is on one page.

## Result

- A system now keeps going by itself each week, and Home says what's due today and how to do it.
- The month grid shows every habit in every area on one page, like the paper tracker.
- 345 tests pass.
- Not built yet: numbers such as weight, with a graph, like the column on the paper tracker. A reminder for each habit.
- No real plan has been made with the new instructions yet, because each one costs money.

Revisit after a month of use: whether the planned days are right, and whether the small version gets used.

## Troubleshooting

- **Deliberate bugs found gaps in the tests.** Eighteen small bugs were put into the code on purpose, to see whether the tests noticed. Three in the month grid went unnoticed: areas out of order, opening a month that hasn't come, and ticking a day that hasn't come. Checks were added, and all eighteen are now caught.
- **A test failed because its own data was wrong.** It expected one habit before another, but the test data created them the other way round. The data was fixed, not the rule.

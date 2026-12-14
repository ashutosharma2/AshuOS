# ADR-006: The history keeps one entry per finished thing

- Status: Accepted
- Date: 2026-12-13

## Scenario

The activity grid, stats and recaps all need the same answer: what was finished, and when? If each of them works it out alone, they'll disagree. So there is one history, and all of them read it.

## Obstacle

- **Counting twice.** Ticking, unticking and ticking again is one finished task, not two.
- **Mistakes.** A task ticked by accident must be easy to take back, without leaving a false achievement behind.
- **Deleting.** Tidying up old tasks shouldn't erase the fact that they were done.
- **What came before.** Things were already being finished before the history existed.

## Action

Each finished task, milestone or goal gets one entry. Its place in the history comes from what it is and its id, so finishing it twice lands in the same place.

| When | The history |
|---|---|
| Something is finished | Gets an entry: title, time, area of life, goal, and the time estimate |
| It's opened again | Loses the entry |
| It's finished again later | Gets one entry, at the new time |
| A finished thing is corrected | Its entry is corrected too |
| A finished thing is deleted | Keeps the entry. The delete message says so |
| An entry is taken out by hand | The thing goes back to not done. If it was deleted, the entry is removed |

An entry is saved in the same step as the change that caused it, so one can't be saved without the other. Each time the app opens, it also adds anything the history is missing. That covers everything finished earlier, and a save that was cut short.

What counts for now is finishing. Habits and memories join when they become real. Creating, editing or opening something doesn't count, and neither does opening the app. The time something was created is already saved with it.

Alternatives considered:

- **A log of every tick and untick.** Nothing would ever be removed, but every reader would have to work out what still counts, and nothing planned needs the trail.
- **No history, just read the finished tasks and goals.** The simplest, but deleting a task would change the past.

## Result

- Nothing can be counted twice, however often it's ticked.
- The grid, stats and recaps can read one list without any rules of their own.
- The history doesn't show that something was finished, opened and finished again. Only the last time counts.
- If a goal finished in March is opened again in June, it no longer counts for March. Recaps will have to decide whether to keep their own copy.
- A day can't be corrected yet. Ticking yesterday's task today counts for today. That's in the [backlog](../../BACKLOG.md).

Revisit when habits and memories join, when recaps are built, or if the trail of changes turns out to matter.

## Troubleshooting

None.

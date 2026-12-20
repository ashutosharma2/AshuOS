# ADR-013: A number is followed over time, and never counts as progress

- Status: Proposed
- Date: 2026-12-20

## Scenario

My paper tracker has a column for weight beside the habits. Some goals are about a number, like weight, pages read or the longest swim, and a tick doesn't say how it moves.

## Obstacle

- One day says little about something like weight. It goes up and down by itself, and a single high value can feel like failure.
- Higher is better for some numbers and worse for others, and the app can't know which.
- Progress in AshuOS comes from finished things ([ADR-006](006-one-entry-per-finished-thing.md)). If a number also moved a goal, the same effort could count twice.

## Action

| Piece | Rule |
|---|---|
| Number | A name, a unit (optional), a target (optional), and one goal at most |
| Value | One a day. A second one on the same day replaces the first, and the form shows what's there before that happens. Days still to come are refused |
| Graph | A dot for each day, and a line for the average of the last seven days. The target is a dashed line. Pointing at a day reads its value, and every value is also in a list |
| Change | The latest value against one from at least a week before, with the real number of days |
| Colour | Never green for good or red for bad. The app says how it moved, and I judge it |
| Progress | A number is never in the history and never moves a goal. Deleting the goal keeps the number |

It lives on the Habits page, under Numbers, and on its goal's page.

The graph is drawn with Flutter itself. `fl_chart` is on the list of packages, but one line with dots didn't need it.

Alternatives considered:

- **A number that finishes a milestone when it reaches the target.** Handy, but a weight can reach it on Monday and leave it on Tuesday.
- **Several values a day.** Needed for things like water, but then each number has to say whether to add them up or average them.
- **A tracker for each subject,** such as sleep, money or caffeine. Ready to use, but one general number covers them, and I only add what I care about.

## Result

- The average shows where a number is going, so one day matters less.
- Anything that can be measured once a day can be followed, without new code.
- Values are typed by hand. Nothing is read from Apple Health or a scale.

Revisit after a month of use: whether one value a day is enough.

## Troubleshooting

- **A deliberate bug found a gap in the tests.** Saving a new name was made to throw away every value, and no test noticed. One does now.

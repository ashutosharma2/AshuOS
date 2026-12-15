# ADR-007: Projects end, systems keep going, and habits can sit inside systems

- Status: Accepted
- Date: 2026-12-14

## Scenario

Between a goal and its tasks, the product spec has projects and systems. A project is a finite effort, such as building a website. A system is a process that repeats, such as gym training.

## Obstacle

- A system and a habit both repeat, so it wasn't clear how they differ.
- A task could now point to a goal and to a project, and the two could disagree.

## Action

| Piece | Rule |
|---|---|
| Project | Has an end. Finishing it puts it in the history |
| System | Has no end. It can be stopped and started again. Stopping isn't an achievement, so it never enters the history |
| Habit | One repeated action, such as "go to the gym three times a week". It can belong to one system, or stand alone. Built when habits become real |
| Goal | A project or system belongs to one goal at most |
| Task | Belongs to one project or system at most, and then has the same goal as it |
| Moving to another goal | The tasks move too, and lose the old goal's milestone |
| Deleting | Deleting a goal keeps its projects and systems. Deleting a project or system keeps its tasks |

Projects and systems are one kind of record with a type, so "one project or system at most" needs a single link and can't be broken. They live in Goals, beside the goals, and on the page of the goal they belong to.

A project says how many of its tasks are done. A system only says what is waiting, because it has no end to count towards.

Alternatives considered:

- **Habits and systems kept separate.** Simpler, but the same routine could end up entered twice.
- **Systems without habits, as a kind of repeating task.** Then habits would have nothing left to do.
- **A task with its own goal inside a project with another goal.** More freedom, but the goal's page and the project's page would disagree.

## Result

- Every task has one clear way up: to a project or system, then a goal.
- Until habits are real, a system can only hold tasks.
- Projects don't link to a milestone, only to a goal.

Revisit when habits become real.

Habits became real on 2026-12-15 ([ADR-011](011-systems-run-on-habits.md)). A system now runs on its habits, and deleting a system deletes its habits, while the history keeps the days they were done. Tasks can still sit in a system, but plans no longer put them there.

## Troubleshooting

- **Editing a task could remove its goal.** If the goals hadn't loaded, saving a task dropped its link without a word. Found while rereading the form. The form now keeps links it can't look up, and a test checks it.

# ADR-004: How goals, milestones and tasks link

- Status: Proposed
- Date: 2026-12-03

## Scenario

The product follows one chain: vision, goals, milestones, projects and systems, tasks, progress, reflection. The spec sets the order. It doesn't say how the pieces link, and real records can't be saved until that's settled.

## Obstacle

- One action can serve two goals. A run could count for "get fit" and for "run 10 km". If both get the credit, stats and recaps count it twice.
- Finishing tasks isn't the same as getting somewhere. Ten finished study sessions don't prove the subject was learned.
- Deleting one thing can break the things that point to it.

## Action

| Piece | Rule |
|---|---|
| Vision | Plain words on the goal ("Why it matters") for now. It gets its own records later in phase C |
| Milestone | Belongs to one goal and is saved inside it |
| Task | Belongs to one goal at most, and to one of that goal's milestones at most. It can also stand alone |
| Area of life | Every goal has one. A task takes its goal's area when the goal is chosen, and can change it |
| Progress | A goal's progress is its finished milestones. Finishing a task never moves it |
| Finishing | Only the person marks a milestone or goal as finished. Nothing finishes by itself |
| Deleting a goal | Its milestones go too. Its tasks stay, without a goal, and what was done stays done |
| Deleting a milestone | Its tasks stay with the goal |

Projects and systems aren't built yet. The plan is the same rule: a task belongs to one at most.

Alternatives considered:

- **A task can serve several goals.** More flexible, but needs a rule for sharing the credit. A single link can become several later without losing anything. Going the other way would lose links.
- **Progress from finished tasks.** Easy to collect, but it rewards many small tasks over real progress.
- **Deleting a goal deletes its tasks.** Simpler, but it erases a record of things that really happened.

## Result

- Nothing is counted twice.
- A goal without milestones shows no progress, even when its tasks are done. That's deliberate.
- The run that serves two goals has to pick one.

Revisit when projects and systems are built, or if one goal per task gets in the way.

## Troubleshooting

None.

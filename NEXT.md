# Next: one task

**Phase C, step 3: projects and systems**

Goals have milestones and tasks, and finished things are kept in a history. The spec also has projects (a finite effort, such as "build a cloud project") and systems (something repeated, such as "gym training").

1. Decide how a system differs from a habit, because both repeat. Record it as ADR-007.
2. Create, edit, finish and delete projects and systems, linked to a goal.
3. Let a task belong to one project or system at most, the same rule as for goals (ADR-004).

Done when: a project and a system can be created, have tasks, and are still there after restarting the app.

After that in phase C: vision items, postponing tasks, correcting the day something was finished.

## End of every phase
- Update README.md, docs/architecture.md (solid = built, dashed = planned) and docs/project-story.md.
- Run `dart format`, `flutter analyze` and `flutter test`. Run the app and look at it.
- Commit, add one line to LOG.md, set the next single task here.

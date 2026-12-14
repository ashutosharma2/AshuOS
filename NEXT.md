# Next: one task

**Phase D, step 1: the morning plan**

The app waits to be opened and shows a list. It should say what to do today, as soon as the day starts. The plan comes first, because a notification is only as good as what it says.

1. Pick up to three tasks for today from everything that's open: what's planned, what's due, what's marked to do first, and goals that haven't moved for a while. Plain rules, the same answer every time. Record them as ADR-008.
2. Say why each one was picked, in a few words.
3. Accept, swap or skip each suggestion. Nothing is planned until it's accepted.
4. When a goal has nothing to do next, ask for the first small step.

Done when: opening Home in the morning shows today's plan with reasons, and accepting it is still there after restarting the app.

After that: a notification at a chosen wake-up time (needs a new package), then running on a phone. Real habits, vision items and postponing come after.

## End of every phase
- Update README.md, docs/architecture.md (solid = built, dashed = planned) and docs/project-story.md.
- Run `dart format`, `flutter analyze` and `flutter test`. Run the app and look at it.
- Commit, add one line to LOG.md, set the next single task here.

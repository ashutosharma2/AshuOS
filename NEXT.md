# Next: one task

**Phase D, step 2: the wake-up notification**

Home now says what to do today, but only when it's opened. One notification at a chosen time should bring it.

1. Decide which device it has to reach first. On a phone, the app has to be installed there.
2. Agree on the package: `flutter_local_notifications` covers all five platforms. The plan stays on the device.
3. Let me choose a wake-up time and switch it on. It's off until then. Add a choice to hide the details on the lock screen.
4. Prepare the coming mornings ahead of time, and prepare them again whenever the plan changes, because the app may be closed when the time comes.

Done when: at the chosen time, with the app closed, the notification says where to start, and tapping it opens Home.

After that: real habits (inside systems), then vision items and postponing.

## End of every phase
- Update README.md, docs/architecture.md (solid = built, dashed = planned) and docs/project-story.md.
- Run `dart format`, `flutter analyze` and `flutter test`. Run the app and look at it.
- Commit, add one line to LOG.md, set the next single task here.

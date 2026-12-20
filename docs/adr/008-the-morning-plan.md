# ADR-008: The app suggests up to three things a day, and says why

- Status: Accepted
- Date: 2026-12-14

## Scenario

The app waited to be opened and then showed lists. It should come forward in the morning with what to do, so I don't have to work that out myself.

## Obstacle

- Always picking the most urgent thing leaves long-term goals untouched.
- Too many suggestions are one more thing to manage, and finishing early shouldn't bring more work.
- Nothing may be planned without my approval.
- A suggestion without a reason is hard to trust.

## Action

Home opens with the day in two lines: where to start, and how much there is. Below that, suggestions fill the day up to **three things**, counting what's already planned or done.

A suggestion is a task without a day, and its reason is the first of these that fits:

1. It's marked to do first.
2. Its project or goal is due within 14 days.
3. Its goal has been quiet: nothing finished for 7 days.
4. It's next for a goal.
5. It's on the list for any day.

Three rules keep it balanced:

- **Goals take turns.** A goal gets a second place only once the others have had one.
- **The last place goes to a quiet goal**, unless one is already in the day. Deadlines can't crowd out everything else.
- **One nudge a day.** A goal with nothing to do next asks for one small step, at most one goal a day.

Each suggestion can be added to today, opened, or skipped until tomorrow. Nothing changes until then. The same records always give the same suggestions: there's no randomness and no outside service.

**Added 2026-12-20:** what's left of today can be moved to tomorrow in one tap. Nothing else is suggested for the rest of that day, so letting go of it doesn't fill it up again. It can be undone.

The plan is worked out again when the app comes to the front and when a new day starts. The date is checked every minute, because a single timer set for midnight can stall while a computer sleeps.

Alternatives considered:

- **A score that mixes everything.** More flexible, but nobody could say why something came first.
- **Planning the day automatically.** Less to tap, but then the app decides, not me.
- **AI choosing the tasks.** It could understand more, but it costs money, sends personal goals to another company, and can't be checked by a test. It may help later with breaking down big goals.

## Result

- Every morning has an answer to "what should I do?", with a reason.
- A day with three things in it gets no more suggestions, even when they're all done.
- The numbers (3 things, 7 days, 14 days) are guesses. They're in one place and easy to change.
- It doesn't know how much time there is, because it can't see a calendar yet.
- It still waits to be opened. The notification is the next step.

Revisit after two weeks of real mornings.

## Troubleshooting

- **The first idea for the quiet-goal rule only looked at what was left of the day.** Accepting two urgent suggestions would have pushed the quiet goal away. Found by working through an example before writing the code. The rule looks at the whole day, and a test checks it.
- **A suggested task couldn't be opened from Home.** An existing test caught it.

# ADR-010: Claude suggests a plan for each goal, with my own key

- Status: Proposed
- Date: 2026-12-14

## Scenario

I add a goal and then have to work out the milestones, the routine and the first tasks myself. AshuOS should do that as soon as the goal is saved, for any goal.

## Obstacle

- Plain rules can't plan "pass the AWS exam" and "get better at talking to people" equally well.
- Goals are personal, AI can be wrong, and it can cost money.
- The repository is public, and an app can't hide a key that's built into it.

## Action

I tested the free AI built into Apple devices first, on a Mac with three and then four goals. It confused one AWS exam with another, and planned "read book 1" as done after 12 pages. Its plans weren't good enough to live by. Apple's larger model needs approval from Apple, and its requests failed here.

So AshuOS asks **Claude**, made by Anthropic, for one plan per goal.

- **My own key.** I type it into the app. It's kept in the Keychain of the iPhone or Mac, never in the app's data or the repository.
- **Only three things are sent:** the goal's title, why it matters, and its area of life. Not the target date, the tasks, or anything else. A test checks this.
- **By itself, once.** With a key saved, a new goal gets its plan straight away. The plan is kept until it's used or turned down, so leaving the page never pays twice. Another one is made only when I ask.
- **A suggestion, not a decision.** Milestones, one system and three or four first tasks are shown, and I take out what doesn't fit. Nothing is saved until I use it, and then all of it is saved together.
- **The answer isn't trusted.** It has a fixed shape, and every title, number and day is checked. A name that's too long is shortened. Anything odd is turned down, not repaired.

Alternatives considered:

- **The AI built into Apple devices.** Free and private, but too often vague or wrong. Worth testing again when it improves.
- **Ready-made plans.** Reliable and free, but only for goals I thought of beforehand.
- **A server that holds the key.** Safer for an app with many users. This one has one user, and a server costs money and upkeep.

## Result

- Any goal can have a plan. Three real ones were made on an iPhone on 2026-12-14. The two with the final instructions took 5 and 7 seconds.
- They cost between 1 and 3 US cents each, worked out from the tokens used and a price of 4 and 20 US dollars per million.
- It needs the internet, a key and credit. Without them, everything else still works.
- It works on iPhone and Mac. A browser has no safe place for a key, and Android and Windows aren't set up.
- Plans can still be wrong, and the page says so.
- The target date isn't considered, because it isn't sent.

Since 2026-12-15 the system comes with its habits: days, steps and a small version for hard days ([ADR-011](011-systems-run-on-habits.md)).

Revisit after ten real plans: how many tasks were kept, and what they really cost.

## Troubleshooting

- **The first real plan was thrown away, although it was good.** One task's name was longer than 120 characters, and the check refused the whole plan. Names are now shortened, the instructions ask for short ones, and an error shows its code. Lesson: checking an answer strictly shouldn't cost the person the answer.
- **The first test for asking twice proved nothing.** Switching sections keeps the page open, so it never asked again anyway. The test now closes the page too.

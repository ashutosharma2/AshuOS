# ADR-009: The device sends one notification each morning, prepared ahead

- Status: Accepted
- Date: 2026-12-14

## Scenario

Home says what to do today, but only once it's opened. It should reach me when I wake up, on the iPhone first.

## Obstacle

- The app is closed when the time comes, so it can't work out the message then.
- A phone app can't tell when someone wakes up.
- The message can name private things on a locked screen.
- Notifications easily turn into nagging.

## Action

Use `flutter_local_notifications`, with its helper `timezone`. The iPhone or Mac sends the notification by itself. No server is involved, and the plan stays on the device.

- **One a day, at a time I choose.** It's off until I switch it on, and only then does it ask for permission. Home offers it once, until I say yes or no.
- **Seven mornings are prepared ahead.** Each one says what the plan rules ([ADR-008](008-the-morning-plan.md)) would say on that day. They're prepared again whenever the plan changes.
- **It stops after a week** without opening the app, because only seven are prepared.
- **A morning with nothing to say stays quiet.**
- **A suggestion sounds like one:** "You could start with", not "Start with".
- **Locked screen:** it shows what to do. One switch hides that, and it then only says the plan is ready.
- **The settings page shows the next message** exactly as it will come, and can send it to try out, even before there is a task.

It works on iPhone and Mac. Browsers can't show a notification later by themselves. Android and Windows need setup that can't be tested here, so those versions say it isn't available.

Alternatives considered:

- **A server that sends it.** It could use the newest plan even when the app stays closed, but it needs an account, costs money, and sends personal goals away.
- **One repeating notification with fixed words.** Simpler, but "Your plan is ready" every day says nothing.
- **Several reminders a day.** More proactive, and much easier to start ignoring.

## Result

- The message is right as of the last time the app was open on that device.
- If the phone moves to another time zone, the time is wrong until the app is opened again.
- iPhone's Sleep Focus can hold the notification back. The settings page says what to do.
- With a free Apple account, the app has to be installed again every 7 days ([how](../install-on-iphone.md)).
- The iPhone and the Mac each have their own data until syncing is built.
- The Android project now needs a setting from the package's guide. It's in place but untested.

Revisit after two weeks of real mornings, and when syncing arrives.

## Troubleshooting

- **Nothing arrived in the first try on the iPhone.** A small test version asked the phone: AshuOS had no permission, and the setting had never been switched on. It was hidden in Profile, and the test button only appeared once there were tasks. Home now offers it, and the next try arrived.
- **Two breaks weren't noticed by the tests.** Naming a task that was already done, and bothering the device when nothing had changed. Both have tests now.

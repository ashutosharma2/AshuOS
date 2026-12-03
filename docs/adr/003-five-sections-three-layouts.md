# ADR-003: Five sections, three layouts

- Status: Proposed
- Date: 2026-12-03

## Scenario

AshuOS runs on phones, tablets and computers. The product spec sets five main sections: Home, Goals, Habits, Memories and Profile.

## Obstacle

The earlier plan had 13 sections, which don't fit along the bottom of a phone. A single layout would also be cramped on a phone or stretched on a computer.

## Action

Use the five sections, with the navigation placed by window width:

| Width | Layout | Navigation |
|---|---|---|
| Under 700 | Phone | Bar along the bottom, icon and label |
| 700 to 1079 | Tablet | Narrow strip at the side, icons |
| 1080 and up | Computer | 240 px sidebar, icons and labels |

Each section remembers where you were when you visit another. Choosing the section you're already in returns to its start. Icons are Flutter's built-in outlined set, so no icon package is needed.

Alternatives considered:

- **13 sections with a More screen.** The earlier plan. Most of the app would sit behind one more tap.
- **A Lucide icon package.** Closer to the earlier design brief, but another dependency for a small difference.

## Result

- Everything main is one tap away on a phone.
- Layout follows the width of the window, so it also adapts when a window is resized or split on a tablet.
- The bottom bar's labels grow to 1.3 times at most, because five have to share a row. Everything else follows the device's text size in full.

Revisit if the Vision Board earns its own section, or if a section outgrows its screen.

## Troubleshooting

- **The sidebar floated in the middle of the window.** It was only as tall as its contents. No test looked at its height, so it was found by looking at the running app. It now fills the window, and a test checks that.

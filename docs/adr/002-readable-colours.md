# ADR-002: Every text colour is readable on every surface

- Status: Accepted
- Date: 2026-12-03

## Scenario

The emerald palette has five dark surfaces and several text colours. Any text colour can end up on any surface.

## Obstacle

Small text needs a contrast of at least 4.5 to 1 (WCAG AA). Two colours in the first palette missed it:

| Colour | On a card | On a raised surface |
|---|---|---|
| `textMuted` #718078 | 4.41 | 3.74 |
| `accentMuted` #398F70 | 4.65 | 3.95 |

## Action

- Lighten `textMuted` to #8D9B92, so it passes on all five surfaces.
- Keep `accentMuted` as it is, but only for fills and charts, which need 3 to 1.
- Add `borderStrong` #6C8076 for the outline of text fields, which also need 3 to 1.
- Use a warm off-white (#F6F4EE) for main text, and add gold (#D8B866) for major achievements and special memories only.
- Test every text colour against every surface.

Alternatives considered:

- **Use `textMuted` only on the darkest surface.** Keeps the original colour, but the rule is easy to break without noticing.

## Result

- Any text colour is safe on any surface, and a failing colour fails the tests.
- Muted and secondary text are now closer together in brightness.

Revisit if a lighter surface is added.

## Troubleshooting

- **The first `borderStrong` was too faint.** #66796F reached 2.82 on the hover surface. The test caught it, and the colour was lightened.

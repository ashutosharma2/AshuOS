# ADR-012: The vision board and the year are for looking, and photos stay on the device

- Status: Proposed
- Date: 2026-12-20

## Scenario

A goal says what to do, but not what it would look like to get there. I saw a year planner with a board of pictures and notes, and a page with the whole year on it. Both answer something AshuOS couldn't: why am I doing this, and how does the year look from above?

## Obstacle

- A picture feels like progress, and it isn't. The spec says adding one must never finish a goal or move a number.
- Photos are the most private thing in the app so far, and everything in the repository is public.
- They're also large. Goals and tasks sit in one small file that is read in full when the app opens ([ADR-005](005-save-on-the-device.md)).
- A board that was arranged on a phone has to look the same on a computer.
- A year page could easily become a second place to plan, with its own records that drift away from the goals.

## Action

| Piece | Rule |
|---|---|
| Item | A photo or a note, with words, where a photo came from (optional), and one goal at most |
| Place | Saved as a share of the board's width, so the board looks the same on every screen. Items can be moved, resized, tilted and brought forward, by touch, mouse or arrow keys. "Tidy up" lines them up, and can be undone |
| Progress | An item is never in the history and never changes a goal. Deleting the goal keeps the item |
| Where it shows | One item a day on Home, in turn, and a goal's own items on its page. Both are called "What it is for" |
| Photos | Chosen one at a time in the system's own picker, so AshuOS sees only those. A copy is saved in the app's private folder, apart from the records. AshuOS first removes what the camera wrote into it, such as the place and the time it was taken. In a browser it's a separate store. Nothing is sent anywhere |
| Year | Twelve rows, one for each month, drawn from goals, projects and the history. It saves nothing of its own |
| Month | What the month holds, and a theme in a few words. The theme is the only new record, and Home shows it all month |

The picker is `image_picker`, the Flutter team's package.

Alternatives considered:

- **Photos inside the records file.** One thing less to look after, but every photo would be read each time the app opens.
- **Links to the photos in the library.** No copies, but a photo deleted there would leave a hole here.
- **Pictures from Pinterest or a search.** Easier to fill, but it needs an outside service and a licence for each picture. It stays on the list.
- **Dragging projects around on the year.** Nice to use, but a slip of the finger would change a real date.

## Result

- Opening the app shows what a goal is for, not only what it asks.
- The year shows which months are full and which are empty.
- Photos aren't in any backup of AshuOS. Deleting the app deletes them, like everything else in it until phase K.
- On Android, a photo is lost if the system closes the app while the picker is open. It has to be chosen again.

Revisit when syncing is built: photos need their own storage and rules there.

## Troubleshooting

- **The tools for an item were off the screen on a computer.** They were beside the board and scrolled away with it. Found by looking at a picture of the page. They now stay at the bottom on every size.
- **"Full screen" and "Tidy up" were below the board.** On a full board that meant scrolling past everything to find them. They're above it now.
- **Quick moves lost a step.** Two arrow keys in the same moment both started from the old place. The board now keeps the latest place until the save is done.
- **The picker passed on where a photo was taken.** Its option sounds as if it leaves that out, but on an iPhone and on Android the place was copied along. Found by reading the package's code before writing this down as a fact. AshuOS now removes it itself, and a test with an invented place checks it.
- **A deliberate bug found a gap in the tests.** Moving a picture was made to drop its link to a goal, and no test noticed. One does now.

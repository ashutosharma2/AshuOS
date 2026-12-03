# ADR-005: Save on the device with sembast

- Status: Accepted
- Date: 2026-12-03

## Scenario

The roadmap adds saved data in phase K. The activity grid and recaps come earlier and need real records. So goals and tasks are saved on the device from phase C.

## Obstacle

- It has to work on iOS, macOS, Android, Windows and the web.
- `shared_preferences` was already on the list of packages. Its guide says it "must not be used for storing critical data", because a save may not have reached the disk yet.
- These are records of a real life. Losing them silently is the worst thing that can happen.

## Action

Use `sembast`, a small database written in Dart, with `sembast_web` for browsers and `path_provider` to find the app's private folder. New records get their id from `uuid`.

How it's used:

- **One file, in the app's own folder.** In a browser it's the browser's storage (IndexedDB). Nothing leaves the device.
- **A damaged file is never replaced.** By default, sembast deletes a database it can't read and starts an empty one. AshuOS uses the stricter mode: it shows an error and leaves the file alone.
- **One repair.** If the app stops in the middle of a save, the file ends in half a line. That half is cut off, and a copy of the file is kept first. Any other damage is an error.
- **The screen shows only what is saved.** Changes run one at a time, and the list updates after the save. If a save fails, a message says so and a form keeps what was typed.
- **Days and moments are saved differently.** A day ("3 December") has no time, so it never slips. A moment ("finished at 18:30") is saved in UTC, so it stays right in another time zone.

Alternatives considered:

- **`shared_preferences`.** Nothing new to add, but not meant for this, and browsers usually limit it to about 5 MB.
- **`drift` (SQLite).** More powerful. It needs generated code and extra files for the web, which is more to learn and more to break for one person's data.

## Result

- Goals and tasks are still there after the app closes. Checked in a browser by reloading the page. Checked on macOS with a small test program that used the same saving code and stopped right after each of three saves.
- Sample content is gone from Home and Goals, because it must never mix with real records.
- The whole database is held in memory. Fine for one person's records; worth a second look if it grows very large.
- It isn't encrypted, and it isn't shared between devices. Clearing the browser's data deletes what the web version saved. There's no export yet (phase K).
- Two copies of the app must not be open at once on a computer: both would write to the same file.

Revisit when Supabase arrives in phase K, or if opening the app becomes slow.

## Troubleshooting

- **The default would have deleted damaged data.** Found by reading sembast's source before using it. A test now breaks the file on purpose and checks that it's left alone.
- **The stricter mode alone would have locked the app after a crash.** One half-written line made the file unreadable. That's why the single repair exists.

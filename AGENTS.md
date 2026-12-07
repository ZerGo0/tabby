# Agent instructions

## Tests

- While you work, run targeted tests: `swift test --filter '<TestCase>'`. Run `task test` once, at the end.
- After a change to window tracking, focus, or keyboard handling, run `task smoke`. It drives your real windows, so nobody may use the keyboard or mouse while it runs.
- After a change to the switcher UI, run `task preview` and check `docs/preview.png`.

## Checks

- Before the final summary of a change, run `task test`. After behavior changes, also run `task aislop`.
- Never run `task aislop:setup` unless the user asks for the SlopO setup.
- Fix the `task aislop` findings that the change introduces or that the change needs fixed: simplify, give the code one clear owner, or remove dead code. Report unrelated findings that were already there, with evidence, but do not expand the task to fix them.
- Do not hide findings: do not weaken a check, add an exclusion, or move code only to escape a check.
- Consolidate SlopO duplicate clusters that the change introduces. Move callers to the one canonical implementation, with no forwarding aliases, and delete modules that become empty. Add a cluster hash to `.quality-gates/slopo.ignore.txt` only with a comment that gives the reason why a merge is unsafe or makes ownership worse.

## Diagnose the app

- `.build/debug/Tabby --list` prints the windows Tabby would show as JSON, with the startup and snapshot times in milliseconds. Compare it with the real windows when a window is missing or shown twice.
- `Tabby -trace YES` writes one JSON line to stderr for each event: `ready`, `shown` (items, selection, and panel frame), `command`, `focus`, `cancel`, and `error`. Add `-shortcutModifiers '(control)'` to test next to an installed copy that uses Option.
- Window filters follow AltTab (`src/logic/WindowDiscriminator.swift` and `src/logic/Windows.swift` in [alt-tab-macos](https://github.com/lwouis/alt-tab-macos)). Check its rules before you change which windows Tabby shows.

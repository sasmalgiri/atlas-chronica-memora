# GUI walk 2026-12-08 — the real app on the owner's Mac

The app was started with `--ui-test --acceptance-case` (a throwaway ledger and folder; the owner's preferences saved and
put back) and, for the paid steps, `--ui-walk-simulated-plan=aiIncluded` (a simulated plan: nothing is sent or bought).
It was driven with keystrokes and clicks and photographed with `screencapture`. The screen is a 1470 × 956 pt laptop.
Pictures are cropped to the app window.

| Picture | What it shows |
|---|---|
| `01-first-launch.png` | Before the fix: the window was 1,909 pt tall, the profession chooser's Save and Later below the screen |
| `04-relaunch-fixed.png` | After the fix: the window fits (847 pt), the whole chooser shows, the "See plans" strip only (no paywall) |
| `06-saved.png` | Lawyer chosen: "Start a matter", "Matters", "YOUR WORK · Lawyer or litigation support", the lawyer's task cards |
| `23-outputs.png` | Outputs after the fix: the header and the four tabs are visible (they were drawn under the toolbar) |
| `32-read-with-plan.png` | Evidence ▸ Read all folders: 10 read, 9 ready to cite, the one unreadable scan under Needs attention |
| `41-matter-opened.png` | New matter created and opened at once: back to "Matters", the lawyer template's tasks on the map |
| `42-everything-else.png` | Everything else: the lawyer's everyday tools first, the full list in everyday names |

## Found and fixed

1. **The window was taller than the screen** (1,909 pt on 956 pt). The chooser sheet had no largest height; this
   morning's clamp change (0e1597e3) took SwiftUI's inflated `contentMinSize` as its floor, so the window was never fitted;
   Outputs was not pinned to the viewport. Now: the sheet is capped (`maxHeight: 680`), the clamp's floor is the size the
   root content asks for (1040 × 640) and it does not fight a window pushed straight back (the CI loop), and every detail
   screen is pinned (`ViewportPinned { detailStack }`).
2. **Outputs' header and tabs were drawn under the toolbar** — the same cause; fixed by the pinning. Its Export button,
   cut to "…or docu…", is on its own row.
3. **Create matter hung**: the sheet waited for the answer to macOS's notification prompt before closing (ten minutes,
   unanswered in the corner). Reminders are now scheduled without being awaited (`CaseReminders.scheduleSoon`).
4. **The window title said "Cases" over "Matters"** — the Cases screen set its own title, and the window did not watch the
   chosen profession. Both now follow it at once.
5. **New matter's sheet said "case"** ("the question the case is to answer", "New workspace for this case") — now the
   person's word.
6. Outputs' empty state pointed to "the Ask tab", which no longer exists — now "Search ▸ Ask a question".

Pinned by `PersonaWalkShellTests.guiWalkFixes`.

## Later the same day (b57f2311 and after)

7. The case map's nine header controls wrap onto a second line (were cut to "What…", "Hist…", "Next…").
8. The sidebar's reading panel counts in everyday words (Opened, Passages, Searchable, Names, Dates, Links).
9. The map's menus use the person's word: "Search this matter" / "Matter tools" (investigators keep "Search this case" /
   "Case tools", the names Help quotes).
10. Settings' self-check badge no longer says "passed" beside "13/16": it says "No blocking problem · 3 minor checks to
    look at · 13 of 16 passed".
11. Settings ▸ Online seen: Private / Online (your own key), with the plain line that Private sends nothing.

The window can be resized by hand (846, 840, 800 and 600 pt all held once the chooser sheet was closed).

## Still open

- The four automated UI tests could not see the window: the test runner's Accessibility permission did not take effect
  in this session. The walk above was done by hand instead.
- The live accuracy run: the 4 December test key file is gone and the bench key is revoked (HTTP 401, nothing spent).

# L8 "It feels finished" — polish pass (2026-12-07)

Programme item L8 (`docs/LOVABLE_PROGRAM.md`): accessibility (VoiceOver labels, keyboard), every empty state names one
next step, plain language everywhere, one product name, consistent persona counts. This pass is a code audit of
`Kalsmritikosh/UI/**/*.swift` (206 files) with fixes and source-scan tests; it is not a GUI walk. What a person still
has to see on the screen is listed at the end.

## What was checked, and how it stays checked

| Check | Scan (all in `KalsmritikoshTests/LovableProgramTests.swift`, extension "L8") | Result before → after |
|---|---|---|
| Icon-only buttons have a VoiceOver label | `l8IconButtonsLabelled`: every `Button` whose label closure is only an `Image(…)` must carry `.accessibilityLabel` (in the label or its modifier chain). `Label(…).labelStyle(.iconOnly)` buttons already read their text. | 4 unlabelled of 14 → 0 |
| A row that opens on a click also opens from VoiceOver and the keyboard | `l8TapRowsReachable`: every `.onTapGesture` has an `.accessibilityAction` beside it (dimmed overlay backdrops excepted — the overlay has its own close control) | 9 click-only rows → 0 |
| Empty states name the next step | `l8EmptyStatesNameNextStep`: a bare `Text("No … yet")` must say what to do, or have the next-step text/control on the lines under it (notes inside a menu or picker excepted). The case tools' empty, failed, blocked and access states keep their own check (`SmartMapS12Tests.statesNameNextAction`). | 13 bare → 0 (and a few more given a next step while there) |
| Plain words on user screens | `l8PlainWordsEverywhere`: no sentence-like literal in the UI uses ledger, ingest…, evidence-gated, grounded, knowledge object, KO, chunk, embedding, persona, kalsmritikosh, canonical, enrichment or schema. Interpolated code, log lines, identifiers, keys and SQL are not read. A line that must keep a technical word carries `// jargon-ok: <why>` — the waiver the RC-8 guard already uses. | 337 literals → 0 (40 lines newly waived, 55 in all — developer diagnostics under Settings ▸ Advanced, the Processing screen's stage names, the reading modes' own names, the retired module's name and the `kalsmritikosh://` link scheme) |
| One product name | `l8OneProductName`: no earlier name (Atlas Chronica / Chronica Memora / Investigator Workbench) in UI, App or Core code lines, the user manual, the beginner guide, the site, the App Store listing or the support page; Home, the introduction and the plans say "Investigations Made Easy". | already clean; now guarded |
| One count of professions | `l8ProfessionCountsAgree`: the chooser offers 9 (`WorkProfile.offered(contentCreator: false)`; the tenth case of `WorkPersona`, Content creator, is retired and off); the Help recipes are one per offered profession; every "N professions/personas" in code lines, the manual, the beginner guide, the site, the listing and the support page says nine. Home shows the same chooser; the sidebar names the chosen profession. | site said "10 professions" (2×), Home offered 5 older "lens" cards → nine everywhere |

The existing language checks still run: `LovableProgramTests.plainWordsOnTheCorePath`, `HelpRegistryTests.noAbsoluteClaims`,
`SmartMapS12Tests.controlHelp` / `statesNameNextAction` / `voiceOverAndTextSize`, and the guard `ci/guards/ui-language-contract.sh`.

### On "ten personas"
`WorkPersona` has ten cases, but `contentCreator` is retired (`ProductModule.contentCreatorPersona`, disposition
`.retire`, in `ProductModuleFlags.switchedOffByAISplit`) and is not offered (`WorkProfile.offered(contentCreator:)`).
So nine is the right count on every screen, in Help (`HelpRegistryTests.nineRecipes` already pins nine recipes and "no
Content Creator") and on the site; no recipe was added. The two code comments that say "all 10 personas"
(`WorkCenterView.swift:280`, `WorkCenterEngine.swift:205`) count the job catalogue, which still holds the retired
profession's jobs; they are comments, not user text.

## What was fixed (file:line after the change)

Accessibility
- Back / Forward toolbar buttons labelled — `Kalsmritikosh/UI/RootView.swift:757`, `:764`.
- The sidebar header icons read their screen's name and blurb, and say which is selected — `RootView.swift:1304`.
- The model-advice disclosure chevron says "Show details" / "Hide details" — `SettingsView.swift:2843`.
- Click-only rows now open from VoiceOver and Full Keyboard Access (an accessibility action with the same effect):
  past conversations `AskView.swift:1518`, recent documents `SourcesView.swift:302`, Work Center documents
  `WorkCenterView.swift:400`, answer evidence steps `QualityStrip.swift:440`, timeline rows `TimelineView.swift:116`,
  `:143`, `:316`, table cells `TableWorkbenchView.swift:86`, relationship-graph names `RelationshipGraphView.swift:150`.

Empty states that now say what to do next (examples): Ask's past conversations (`AskView.swift`), Processing's file and
folder panels ("add a folder in Sources", `LiveDashboardView.swift`), Completeness, Data Lab, saved views ("name one below
and choose “Save view”", `WorkspacesView.swift`), a case's tasks ("add one below", `CaseFileView.swift`), the case brief's
question and steps (`CaseMapBriefPanel.swift:134`), recorded states (`CaseMapChangesPanel.swift`), allegations in "Link to
allegation…" (`CaseMapInspector.swift:534`), "No open cases — start one in Cases" in the studios' Fill-from menus
(`StudioCaseControls.swift:39`, `PersonaStudioShell.swift:348`), email participants, AI runs, causes, the evidence chart.

Plain words
- "ledger" → "library" on every user screen (the app already calls the whole store "the library" — "Whole library",
  "Open or create a library"); a case's store is "this case's encrypted records". 60+ messages such as "The library isn't
  open yet; nothing was exported." (case tools, exports, map, search, backup, encryption, recovery key, Move to a new Mac).
- "Ingest All" → "Read all folders" (Sources `SourcesView.swift:199`, the File menu `KalsmritikoshApp.swift:143`, the
  palette `PaletteCatalog.swift:154` — "ingest" kept as a search keyword, Help); "file(s) ingested" → "file(s) read";
  "Recently Ingested" → "Recently read"; Settings group "Ingest options" → "Document reading" (`SettingsView.swift:191`,
  `:1808`, palette `PaletteCatalog.swift:126`), "OCR images during ingest" → "Read text in images and scans"
  (`SettingsView.swift:1348`), "File-type ingest guide" → "File-type reading guide" (`:1455`).
- "KO id" / "Source KO" / "chunk #" → "Document id" / "Source document" / "passage #" (`EventDetailSheet.swift:253`,
  `Shared/SourceViewer.swift`, `SearchView.swift:282`, `QualityStrip.swift`); "canonical identity" → "every spelling of its
  name brought together" (Dossier); "grounded" → "comes from" / "cites" (Ask, Answers, History, the tips); "enrichment" →
  "reading" (Processing, the sidebar's stop prompt); "schema compiles" → "rules check out" (Compliance board);
  "Backup OK — schema v…" → "Backup OK — format …".
- "persona" → "profession" / "your work" on user screens: the sidebar label "PERSONA · INVESTIGATORS" now reads
  "YOUR WORK · INSURANCE INVESTIGATOR (SIU)" — the chosen profession in the chooser's words (`RootView.swift:990`); the
  plans "all nine professions" (`PurchaseGate.swift:295-296`, `HomeView.swift:235`, `SettingsView.swift:2393`); Work
  Center search, Data Lab, workspaces' tags, the jobs screen; Help's "Your work" topic.
- The glossary in the Guide names the plain terms (Library, Document, Passage) — `GuideContent.swift:200-202`.
- Stale pointers fixed: "Settings ▸ Optional ingest ▸ Managed evidence copies" (no such group) → "Settings ▸ Document
  reading ▸ Managed evidence copies"; "resume any time from the Live panel" → "from Evidence ▸ Processing"; "File-type
  ingest guide" was said to be under Your data — it is under Answering & modes.
- An internal note removed from the saved-views text ("Filters are wired to the review model as F2 lands more targets").

Counts
- Home: until a profession is chosen it shows the one chooser of the nine professions (`YourWorkSection`, as in the
  introduction and Settings ▸ Your work) instead of five older "lens" cards — `HomeView.swift:37`.
- Home's plans card said "Three plans" over four names; Settings ▸ Subscription said three and left out Highest Precision
  — both say four now (`HomeView.swift:234`, `SettingsView.swift:2393`).
- The site said "10 professions" twice — nine (`docs/index.html:302`, `:366`).

Generated documents regenerated from the registry: `docs/USER_MANUAL.md`, `docs/HELP_COVERAGE_MATRIX.md`,
`docs/BEGINNER_GUIDE.md`; `docs/FEATURE_SWITCHES.md` rows follow the renamed Settings group and switch.

## What still needs a person at the Mac (GUI walk checklist)

1. VoiceOver (⌘F5) on Home → Cases → a case → Ask → Sources → Settings: every control is read by a name, not a symbol
   name ("chevron.backward"); the sidebar header icons read their screen; the "YOUR WORK · …" label names the profession.
2. Full Keyboard Access (System Settings ▸ Accessibility ▸ Keyboard) and Tab: reach and open a past conversation, a recent
   document in Sources, a timeline row, an answer's evidence step, a Work Center document, a table cell — the
   accessibility actions added here are what these use; a plain Tab ring on the rows is not drawn by SwiftUI and needs
   the walk to confirm it is acceptable.
3. Home on a fresh install (no profession chosen): the nine-profession chooser shows, choosing one switches Home to the
   workbench at once, and the sidebar label follows.
4. Text size: the larger text sizes on the changed empty states (longer sentences) wrap and do not truncate.
5. The paywall's lead names Workbench, credit packs, AI Included and AI Pro but not Highest Precision, and its title
   says "three ways to pay": pricing copy for the owner to confirm (not changed here).
6. `Core/LegalNotice.swift` says "All nine personas" in the legal notice: counsel-reviewed text, left as written (the
   count is right; the word is the owner's or counsel's call).

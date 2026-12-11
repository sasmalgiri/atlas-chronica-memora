# CS3c · The English that still showed in a translated interface — result

Owner instructions of 10 December 2026, Language and Country §1 ("cover … prompts, errors, notifications, keyboard help,
VoiceOver, help, sample cases, receipts and generated report templates; localize complete phrases, plural forms …; use
stable keys"). Branch `investigations-next`, from `e9163abd`. Catalogue layout as in `CS3A_RESULT.md`.

## 1. What moved into the catalogue

### Messages built in code (135 Swift files)
- **847 new `Localizable` keys, 57 new `Shell` keys, 2 new `CaseContext` keys.** Status lines, notices, errors, counts,
  confirmations, VoiceOver labels and tooltips that were assembled as English `String`s now go through
  `String(localized:…, bundle: L10n.bundle)` (or `Text("…")`) as complete phrases. Among them, the places named in the
  instruction:
  - Ask and Answers: the evidence summary, the copied answer's confidence line, the conflicts button (QualityStrip).
  - Timeline and Export Center: the export status lines.
  - Guide: the result count and the case-template lines.
  - Knowledge, Navigation map, the case map's workspace model and tools panel: every notice.
  - Auto-fill (`AppState+AutoFill`), ACH analysis, case search (counts line, zero-match statement, receipt lines) and
    the audit chain's status lines.
  - The rules pass: "%lld new lines your records prove, after Auto-fill." and its siblings are three complete keys. The
    reason is no longer glued on in English.
  - The context line: the legacy summary with a suggestion is one key (`context.legacy.summarySuggested`). The
    conflict error's "It is now: …" is one key (`context.error.conflict.now`). The context history line ("who, when —
    reason (where the suggestion came from)") is built from complete phrases.
  - The case map's card values and notes (CS6_RESULT): card families, origins, marks, hints, "not recorded",
    "more…" (`Shell` `map.card.*`, `map.origin.*`).
  - The case file:
    - `CaseSection` titles and subtitles were plain `String`s shown verbatim. They are now `LocalizedStringResource`,
      so all 44 sections are in the catalogue.
    - The at-a-glance metrics are labelled phrases, the verification-history line is built from complete phrases, and
      the header counts ("3 open questions", …) carry real plural forms.
  - The purchase strip, including in the sample case: the sentences and the button titles were plain `String`s shown
    verbatim ("Subscribe", "Update payment").
  - The case tools' error states: the "doing …" action of `CaseToolState.from(_:doing:)` (17 sites).
  - The case map legend's keyboard lines now read the keyboard topic's translated steps (`HelpText.caseMapKeyboard`).
- **Plural forms instead of "(s)".**
  - English keys with their own singular: 77 → 269.
  - Keys still spelled with "(s)" fall from 78 to 49. All 49 now have real plural forms, so "1 field needs a decision"
    is shown, never "1 field(s)".
  - English forms are in `l10n/translations/Localizable/en.json` and `Shell/en.json`.
  - Where two counts share a sentence, the counts are labelled instead ("not searched: 7"), so no plural is chosen in
    code.

### Help (part 2)
- **The `Help` table** (`Kalsmritikosh/Localization/Help.xcstrings`, 1,901 keys) holds every topic's title, summary,
  steps and notes; the Guide's section titles; the tutorials (title, instruction, expected result, path names); each
  control's tooltip and VoiceOver hint; and the case map's explanation of every line type, state and review state.
- **Stable keys:**
  - topics: `help.<topic id>.title | .summary | .step.<n> | .note.<n>`
  - other entries: `help.kind.*`, `help.tutorial.<step>.<field>`, `help.control.<control>`,
    `help.caseMap.link|state|review.<raw>`
  - (`Kalsmritikosh/UI/Help/HelpText.swift`)
- **The English is generated** from the registry: `HelpRegistryTests.helpSourceMatches` drift-checks
  `l10n/help-source.json`, and `l10n.py sources` writes it into the table.
  - `docs/USER_MANUAL.md`, `BEGINNER_GUIDE.md` and `HELP_COVERAGE_MATRIX.md` stay English, generated from the same
    English values (`generatedDocsMatch` green, unchanged).
  - In English the registry's own words are shown, never a catalogue copy.
- **Stale translations are never shown.** `l10n/translations/Help/_english.json` records the English each translation
  was made from. `merge` drops a translation whose English has changed since, and `check` fails while the table's
  English differs from the registry.
- **Translated into the ten languages.** The Guide, search (which still matches English words), the topic popovers, the
  tutorial overlay, the control tooltips and the map legend all show the interface language.
- **Quoted control names match the controls.** Every control a topic or tutorial step quotes appears in each language
  exactly as that control's own translated label, from `Localizable` or `Shell`. `HelpRegistryTests.helpInEveryLanguage`
  checks this for all 10 languages × 1,901 fields. `controlsExist` still checks the English.

### Translations
- **Two batches** were translated:
  - the new and re-pluralised interface keys: 1,013 keys per language (954 `Localizable`, 57 `Shell`, 2 `CaseContext`),
    plus 11 written by hand for the sample-case strip and the search counts;
  - the `Help` table: 1,901 keys per language.
- **Who translated:** Claude translator subagents, one per language and part, working from the glossary and the
  existing files.
- **State:** `needs_review`, machine drafts awaiting a native professional reviewer (owner task).
- **Checks:** `l10n.py validate` (placeholders, positions, plural forms, links) and the per-language control-label
  check, both 0 problems.

## 2. What deliberately stays English, and why
- **Content, not interface.** Answers, briefs and report text generated from the documents (Brain, the job
  deliverables). Document text, names, quotations and identifiers are kept as written.
- **Records.** What is stored as written: a context's recorded provenance, history reasons, actor names, studio audit
  lines, saved-search names. The words around them are translated, the record is not.
- **Diagnostics.** `KalsmritikoshLog` messages, developer diagnostics and benchmark lines (Settings ▸ diagnostics).
- **Exports.** The case report, claim table and case-map export stay English (`reportsKeepTheirLanguage`). CS5's issued
  documents use the chosen export language.
- **The generated manuals** under `docs/` (English, by instruction).
- **The sample case's documents** (`Resources/Fixtures/ProjectDelta`) are evidence and keep their language. Tutorial
  steps that quote the sample's own words (e.g. the question about Amendment 7) keep them in English, as the documents
  are. Two tutorial lines that quote an English job summary are marked `l10n-exempt`.

## 3. Sample cases, receipts and report templates (part 3)
- **Sample case.**
  - Now translated: the banner, the "Try a sample case" buttons, the purchase strip shown in the sample case (fixed in
    CS3c), the tutorials, the replay buttons and the Help.
  - Still English: the eight ProjectDelta documents (evidence, by design) and the job summaries the sample run produces
    ("Created case … with 8 source(s) in scope", from `PersonaJobService`; listed in §4).
- **Receipts.**
  - The Verify Receipt screen is translated.
  - A receipt's own text (`VerifiableReceipt.markdown`, the sealed JSON) is the issued record. It follows the export
    language where CS5 issues it (`CaseIssuance`), and is otherwise English. It is never re-rendered.
- **Report templates.**
  - CS5's issued documents (`CaseIssueSheet`) are rendered in the chosen export language.
  - The older export paths (case report, claim table, map export, studio packages, the integrity report) are English
    templates. They stay so until each moves onto the CS5 export language. This is a CS5 follow-up, not interface text.

## 4. Limits — what is left
- **English still assembled in code outside the core screens.** A source scan (rules of the new guard plus "(s)"
  endings, applied to the whole app) still finds **~1,040 sites**.
  - Most are in report and answer content or job deliverables, which are out of scope:
    `JobDeliverableExecutors`, `InvestigationContradictionGapService+AIConflicts`, `CaseIntegrityReport`, `Brain/*`.
  - About 300 are interface text in less-used screens and models: `SettingsView`, `StudioStorage`,
    `WorkProductHandoffView`, `DossierView`, `PersonaSliceEditors`, `CaseMoneyModel` notes, `AppState+Erasure`
    messages, `PersonaJobService` summaries, and the paywall's "Subscribe to …" reason fragments.
  - These were not converted in this pass. They show English in a translated interface.
- **The guard covers the core screens only.** `LocalizationConceptTests.noEnglishBuiltOutsideTheCatalogue` covers 39
  core files: plural endings chosen in code, status/notice/error/outcome/result lines from literals, `Text(verbatim:)`,
  glued `+` fragments, and "(s)" endings even inside `String(localized:)`.
  - Extending it file by file as those screens are converted is the way to finish.
  - It is a pattern check: a plain `String` shown through `Text(_:)` without one of these shapes (as `CaseSection` was)
    is not caught.
- **Same English word, two meanings.** The translators found control labels whose single English key serves two
  meanings, so one translation is wrong in one place:
  - "Release" (a legal hold, translated as a software version);
  - "Return" (recording a returned enquiry, translated as "go back");
  - "How an account changed" (a person's account, translated as a bank account);
  - "Dismiss" and "This automatic line is wrong…".
  - The Help quotes the labels exactly as the controls show them. Fixing them needs separate keys in code first.
- **Smaller wording points.** "seal" is both मुहर and सील in Hindi, and "findings" has two Italian terms. These are
  for the native reviewer.
- **Native review.** Every translation is a machine draft until it is reviewed (owner task, unchanged).

## 5. Coverage (from `docs/localization/COVERAGE.md`, regenerated)
- **Core surfaces:** 2,720 / 2,720 in each of the ten languages (100 %).
- **Every key of every catalogue:** 13,283 / 13,283 translatable keys in each language (100 %).
  - Localizable 5,250 keys, Shell 962, CaseContext 803, WorkCenterJobs 4,441, Help 1,901, plus the Info.plist and App
    Shortcuts tables.
  - 83 keys are valid fallbacks (no words, or do-not-translate).
- **Checks:** `l10n.py check` reports 0 problems. `bash ci/guards/localization-catalogues.sh` is clean, and
  `bash ci/guards/run-all.sh` reports all guards clean.
- **Model-name grep:** 25 hits, the pre-existing 25.

## 6. Tests (Xcode, `KalsmritikoshTests`)
- **Localization:**
  - `LocalizationConceptTests` 6/6, with the guard extended;
  - `LocalizationCatalogueTests` 4/4, `InterfaceLanguageTests` 3/3, `LocaleIndependentResolutionTests` 3/3;
  - `HelpRegistryTests` 15/15, including the new `helpSourceMatches` and `helpInEveryLanguage`.
- **The suites named in the task:** 100/100.
  - `LovableProgramTests` 31, `PersonaWalkCaseTests` 11, `PersonaWalkEverydayTests` 14, `GUIWalkFixes20261209Tests` 9,
    `GUIWalkFixes20261210Tests` 5;
  - `CaseWorkspaceChromeTests` 4, `NavigationMergeTests` 13, `CaseMapStoryRenderTests` 5, `AuditChainTests` 8.
- **Suites touching the changed files (134 suites, about 880 tests):** all pass, with these exceptions.
  - Four tests asserted the old English and were updated to the new phrases:
    - `CaseAssistantRunReportTests` ("2 proposals");
    - `CaseMapAccessibilityTests` (the collapsed-group VoiceOver key);
    - `CaseMapClusterTests` (the limit "1,500" is now formatted for the language);
    - `CaseSearchTests` ("not searched: 7").
  - `SmartMapS4SearchTests` was updated too: "1 distinct text · 1 repeated copy", now with plural forms.
  - The tests that timed out under load in the big batches (`AcceptanceLedgerBootTests`,
    `DiagnosticEndToEndTests.dataHealthReportIsComplete`, `BaseCaseJourneyTests`) and those that a host restart left
    unrun all pass when re-run.
  - `BaseCaseJourneyTests` keeps its existing known issue (text recognition does not answer on this machine).
- **Not resolved:** `PurchaseStoreKitTests.billingRetryWithGraceKeepsAccessUntilGraceEnds` failed twice. The StoreKit
  test session reached `.subscribed`, not `.grace`, within its time budget. CS3c changed only message strings in
  `Purchase.swift`, not entitlement logic. Whether it also fails on the base commit was not checked.
- **Not done here:** the on-screen walk in each language and the signed-build steps (owner / CS6 list).

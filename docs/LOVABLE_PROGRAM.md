# The "love it" programme — Investigations Made Easy (owner decision 2026-12-06)

Owner, 2026-12-06: "I am not in a hurry to publish it. I want to make it loved by you … I will publish it after it
complies with all of your conditions to love it."

The agent's verdict on candidate 992afe17 was "passable — yes; love — not yet". This file turns "love" into conditions
that can be checked. Publishing waits until every condition is met or the owner waives one in writing. No new features
outside this programme.

Facts behind it: two read-only audits of 2026-12-06 (first 15 minutes and core flow; the case report), the legal/privacy
review of 2026-12-05 (`release/approvals/legal-privacy.md`), FAIR12-LIVE (`docs/evidence/agent-eval-2026-11-23/`).

## The conditions

| # | Condition | How it is checked |
|---|---|---|
| L1 | **The first 15 minutes work.** A new investigator sees value before paying: introduction → sample case or own documents → first cited answer → report, with no dead end, no unexplained word, and the plan sheet only when they first add their own documents. | A UI test walks the path on the real app; a recorded GUI walk with screenshots; every label on the path read for jargon. |
| L2 | **Simple by default.** One "Start a case" entry; inside a case the five core steps — add documents, ask, timeline, money, report — are visible first; every other tool is one click away under "More", not removed. AI is turned on from one sheet reachable from Ask. | Surface counts (case tools shown, sidebar rows) asserted in tests; the AI sheet path tested. |
| L3 | **The report is the hero.** A report a professional can sign and send as it stands: cover (title, case number, client, date, version, draft/approved), summary of findings, scope and methodology (sources reviewed, AI involvement), findings with exhibits and quotes, chronology and money as real tables, conflicting evidence, limitations, investigator's declaration with signature block; header and "Page N of M" on every page; A4 or Letter; preview before saving. | Read-back tests of the PDF and Word files (sections, page count, header/footer on each page, tables); a rendered page inspected. |
| L4 | **Trust on real-shaped data.** No confident-wrong answer on a fresh held-out set; ≥ 98 % correct; the known checker and money items fixed (harbor uncurrencied split, page re-send loop, E21 two-date drops). | A fresh live fair run (budget needs the owner's approval) scored blind; unit tests for each fix. |
| L5 | **Real investigators have used it.** 3–5 investigators use a TestFlight build on their own cases; every wrong answer and every point where they got stuck is recorded and fixed or answered. | The owner recruits; the agent prepares the pilot kit (guide, in-app "this answer is wrong" report kept on the Mac and exportable by the person, a short questionnaire) and works the findings. |
| L6 | **No known privacy or money defect.** Every open legal/privacy item closed (LS33 transcription, LN21 batch retention, LN29 privilege on re-read); relay money edge cases closed. | The legal/privacy record reads APPROVED; relay tests. |
| L7 | **It holds up at size.** A 5,000-document case imports and answers within stated times on a base Mac, without hangs. | A measured run recorded in `docs/evidence/`. |
| L9 | **Recordings are transcribed well on the Mac, without Google.** Interviews, voicemails and recorded calls become timecoded text on this Mac (nothing sent); the investigator names the speakers. Google transcription on the AI plans is not offered until its key is set (owner 2026-12-06: skip for now). If Apple's current recogniser is not good enough on real recordings, move to Apple's newer on-device engine (macOS 26) before considering Google. | A measured run on real-shaped recordings (interview, phone call, noisy room): word accuracy and time per minute recorded in `docs/evidence/`; the app's texts promise only what runs. |
| L8 | **It feels finished.** Accessibility (VoiceOver labels, keyboard), every empty state names one next step, plain language everywhere, one product name, consistent persona counts. | GUI walk checklist; the existing help/jargon tests extended. |

## Order of work

1. L1 + L2 first-run fixes (paywall after value, one start button, AI sheet from Ask, case tools filtered, ask inside the case, one timeline).
2. L3 the report.
3. L6 open items (transcription decision, LN29, page re-send).
4. L4 checker and money items, then the live fair run (owner budget).
5. L8 polish pass, L7 scale run.
6. L5 pilot (owner recruits), then fix what the pilot finds.
7. Re-freeze, full CI, legal/privacy confirmation, owner decides to publish.

## Status

| # | Status | Evidence |
|---|---|---|
| L1 | in progress — done: no paywall wall (strip + plan sheet at the first paid step), introduction no longer blocks on a folder and says what really happens, one "Start an investigation" → New case…, a real Settings ▸ Online, one product name (2df149c2). Left: a UI-test walk of the path; GUI walk with screenshots | LovableProgramTests |
| L2 | done agent-side — everyday case tools first, the rest under More tools; timeline named where it is; plain words on Home and Ask (d625c280). Then: "Found in the documents" first on the map (7a7f24b3), money from the documents (3fc266b9), ask inside the case — the case-scoped Ask over the case (43d84a66). Surface counts pinned in tests (2026-12-08, `l2SurfaceCounts`): a case's tools 6 everyday ("Found in the documents" first) + 13 under More tools for every one of the nine professions, the map header's Case tools menu split the same way (it listed all 19) and ⌃⌘T opening on an everyday tool; the sidebar 4 areas + 3 (Everything else, Settings, Help) + 2 fixed shortcuts; Home 5 first buttons, one prominent ("Start …"); Evidence 4 tabs, Outputs 4, Search 2 modes; Everything else 20 screens in 3 groups + 23 on "Show all tools", each profession's 5–6 everyday screens first; a case 7 tabs, its preservation/redaction/review-batch work folded for the 4 professions that take in no reports. The AI sheet path: after Ask answers with search results the Online bar's one button opens the one setup sheet the window presents (`l2OneAISheet`, source-level; a click-through is part of the L1 UI walk) | LovableProgramTests |
| L3 | in progress — done: summary of findings, conflicting evidence, declaration + signature block, internal file as Appendix A, PDF/Word header and Page N of M, A4/Letter (250b32b7). Then (8cee9646, 3df23ca4): case reference and preparer on the cover, "How this report was prepared" (period, documents read, sources reviewed, what was carried from analysis), real Word tables and aligned PDF columns (wide tables as labelled rows, nothing cut), preview before saving; a rendered page inspected. Done | LovableProgramTests, EaseFixesBTests |
| L4 | partly — the three known items fixed (2020d549 harbor split, a4b8d60c E21, 7a77b6a6 page re-send loop) and measured on the FAIR12-LIVE recorded replies offline: 101 → 103 of 106 correct (97.2 %), only 3 answers changed, none worse, still 1 confident-wrong (a reader verdict). Left: the picture re-read per page-reading pass on Highest Precision (owner decision), and the fresh blind live run (owner's budget approval, ≈ US$40) | FAIR12-LIVE.md, L4_CHECKER_FIXES.md |
| L5 | agent side done (7170d652): “This answer is wrong…” under every answer (kept beside it in the encrypted ledger, never sent, exported by the person as CSV); docs/PILOT_KIT.md (guide, reporting, questionnaire). Left: the owner recruits 3–5 investigators; then fix what they report | LovableProgramTests.answerWrongReports |
| L6 | partly — LN29 done (7a7f24b3: a privileged mark carries to later versions of a document); LS33 closed agent-side 2026-12-07 (recordings transcribed on the Mac only; online transcription not offered; terms 1.15, privacy policy 7 December 2026); LN21 (counsel) open | legal-privacy.md |
| L7 | measured (defef70a): 5,000 documents into one case through Add documents in 7 min 35 s (91 ms each), a question in 1.9 s, peak 516 MiB, no hangs — on a 10-core 16 GB Mac; a base (8 GB) Mac run is still to do | docs/evidence/SCALE_5000.md |
| L8 | in progress — code audit done (2026-12-07): icon-only buttons labelled for VoiceOver, click-only rows open from VoiceOver and the keyboard, every bare empty state names its next step, plain words on every user screen ("library", "Read all folders", "Document reading", "profession"; technical lines waived as developer diagnostics), one product name, nine professions everywhere (Home's chooser, the site, the plans; four plans named as four). Off-screen pass (2026-12-08): text size (no fixed point sizes outside canvas labels; Home's buttons, a case search's examples and a case's outputs stack when they do not fit), keyboard (⌘1–⌘4, ⇧⌘N, ⌃⌘T now opening on an everyday tool, Esc on the walk's sheets, nothing unfocusable) and VoiceOver on the persona-walk screens (Reading progress headings and named progress, "Example searches" and "Your outputs" groups) checked in tests. Left: the live VoiceOver / Full Keyboard Access / largest-text walk (the checklist in the evidence file says which parts tests now cover) and two owner items (paywall lead and the legal notice's wording) | docs/evidence/L8_POLISH.md; LovableProgramTests l8* |
| L9 | measured and improved (99bd5d90, 0b63a856): four voices, the newer on-device recogniser now used first on macOS 26 — mean word error 31.4 % → 22.4 %, an 8 m 47 s recording in 6 s; names still the weak point; real recordings from the pilot are the real test | docs/evidence/TRANSCRIPTION_L9.md |

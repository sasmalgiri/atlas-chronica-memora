# Evidence — output routes retested in the GUI (gate `output-routes`) — AGENT walk, partial

Candidate: 7529e670028b5cf8ecb43ea6eaa93fb161d55090
Walked by: AGENT (Claude), not a person — the automatic GUI walk `scripts/gui-walk-l1.sh` (owner rule 2026-11-01: agents
replace human review and are labelled as the agent). Date: 2026-12-09, 01:21–01:29 IST (run 7; runs 5 and 6 the same night:
same route results). Build: Debug, development-signed, from the tree committed as 7529e670 (044d6a20 + accessibility
identifiers only), launched with `--ui-test --acceptance-case --ui-walk-simulated-plan=aiIncluded` (throwaway ledger of the
supplier-payment acceptance case; nothing sent or bought; Online off). Each save panel was driven with ⇧⌘G into a temporary
folder; a route passes when a non-empty file appears there (the clipboard route: text on the clipboard) and the app reports
the release recorded. Evidence: `docs/evidence/gui-walk-2026-12-08/l1-and-routes/` (walk-output.txt, exports-sha256.txt —
SHA-256 of every exported file —, screenshots r01…r54).

**This gate stays open:** 15 of the inventory's 54 routes were walked; one of them failed (route 19, below); the others are
marked NOT RUN with the reason. Re-walk needed at re-freeze (and after route 19 is fixed).

## Walked

| # | Route | Result | File (bytes) |
|---|---|---|---|
| 1 | Case file ▸ Log & exports ▸ Case file report… (Markdown) | PASS | Case file - ….md (4,881) |
| 2 | Case log… (CSV) | PASS | Case log - ….csv (6,933) |
| 3 | Exhibit list… (CSV) | PASS | Exhibits - ….csv (113) |
| 4 | Custody report… | PASS | Custody - ….md (6,548) |
| 19 | Outputs ▸ Export timeline, people or documents… — Timeline CSV, Word, PDF; Entities CSV | FAIL | The four files are written (336; 3,384; 16,609; 1,397), but the signed receipt is not: "Export failed: You don't have permission to save the file “Timeline.csv.receipt.json” in the folder" — the sandbox grants only the URL the save panel returned, while the sheet promises a receipt beside every export (`ExportCenterView.export()`) |
| 42 | Case map ▸ Export ▸ map as PDF with its relationship table | PASS | Case map — ….pdf (35,494) |
| 43 | Case map ▸ Export ▸ PNG, then the table as CSV (second panel) | PASS | ….png (114,834) + … — relationships.csv (2,699) |
| 44 | Case map ▸ Export ▸ relationship table (CSV) | PASS | … — relationships.csv (2,699) |
| 45 | Case map ▸ Export ▸ Copy the relationship table | PASS | clipboard: 2,673 characters |
| 46 | Case map ▸ Export ▸ Print the relationship table → print preview → Save as PDF… | PASS | ….pdf (12,486); "Printed. Released and recorded." |
| 47 | Case map ▸ Export ▸ case package (read-only, whole case) | PASS | Case package — ….html (23,784) |
| 49 | Case map ▸ Export ▸ money report | PASS | Money — ….md (353) |
| 50 | Case map ▸ Export ▸ this case's review record | PASS | Review record — ….md |
| 53 | Case file report as PDF… (preview, then Save…) | PASS | Case file - ….pdf (45,567), begins `%PDF` |
| 54 | Case file report as Word… (preview, then Save…) | PASS | Case file - ….docx (19,025) |

## Not walked (with the reason)

| # | Route | Status | Why |
|---|---|---|---|
| 5 | Personal data export… | NOT RUN | needs a person chosen in its picker; the walk does not pick one yet |
| 6 | Export statement for signature… | NOT RUN | needs an interview recorded in the case first |
| 7, 8 | Save notice to send… / Export redaction log… | NOT RUN | need a preservation notice / a redaction made first |
| 9–11 | ACH: Export, Copy report, Print | NOT RUN | needs an ACH matrix built; not on the walk's path |
| 12 | Job result Export… | NOT RUN | needs a Professional Jobs run |
| 13 | Persona studios Copy / Export / Print | NOT RUN | studio drafts not created on this ledger |
| 14, 15 | Work product hand-off: findings, certificate, bundle | NOT RUN | needs findings drafted |
| 16 | Data Lab Export CSV / XLSX / DOCX / PDF | NOT RUN | needs a dataset; module screen not on the walk's path |
| 17, 18 | Work Center report copy/print; Studio outputs Export… | NOT RUN | need a workflow run / a briefing generated |
| 20, 26, 37, 38, 39, 40, 41 | Ask answer menu: Copy answer, receipt, proof bundle, Save answer as text, Send to DEVONthink, AI review Copy | NOT RUN | the answer menu's items carry no identifiers yet; DEVONthink is not installed; the AI review needs AI |
| 21, 22 | Convert; Query / Highlights / Redaction file exporters | NOT RUN | archive-level tools, not on the walk's path |
| 23 | Copy of ids, citation strings, handbook, a link, a secret | NOT RUN | no document text; not on the walk's path |
| 24 | Diagnostics: Compose e-mail | NOT RUN | opens Mail with an attachment; a walk must not send |
| 25 | Transcripts: Export quotes… | NOT RUN | the fixture holds no recording |
| 27–36 | Issue chronology, case story, case slice, cross-document matrix (Markdown, receipt), dossier, notebook report, comparison brief, workspace report and receipt | NOT RUN | each needs its own screen's work product made first; not on the walk's path |
| 48 | Case map: selected branch as a package | NOT RUN | needs a map item selected on the canvas (drawn items carry no identifier) |
| 51 | Export this briefing… | NOT RUN | a new case has no briefing |
| 52 | Export structured exchange (JSON)… | NOT RUN | in the map's Tools panel; not yet in the walk |

## Limits

- Debug development build, not the Distribution build; an agent's walk, labelled as such; not a person's approval.
- Files are checked for existence, size and digest (and the PDF's header); their contents were not read row by row here (the
  app's own read-back and record are reported in its notice).

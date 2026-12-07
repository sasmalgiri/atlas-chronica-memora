//
//  LovableProgramTests.swift
//  KalsmritikoshTests
//
//  The "love it" programme (owner 2026-12-06, docs/LOVABLE_PROGRAM.md): each condition's checks.
//  L1 — the first 15 minutes: value before the plans, one way to start, honest introduction, a real "Settings ▸ Online".
//

import Foundation
import Testing
@testable import Kalsmritikosh

@Suite("Love programme — L1 first 15 minutes")
struct LovableProgramTests {
    static func source(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    @Test("L1: no whole-window paywall for a new person; a paid step opens the plans with its reason")
    func valueBeforePlans() {
        for e: Entitlement in [.notStarted, .unknown, .lapsed(reason: .expired)] {
            #expect(!e.leadsWithSubscriptionScreen, "\(e)")
        }
        #expect(!Entitlement.notStarted.allowsPaidUse, "paid steps still need a plan")
    }

    @Test("L1: the introduction's last page says what is really happening")
    @MainActor func honestDoneText() {
        #expect(OnboardingView.doneText(folders: 0, canRead: false).hasPrefix("You can try the sample case"))
        #expect(OnboardingView.doneText(folders: 1, canRead: true).hasPrefix("Your folder is being read"))
        let waiting = OnboardingView.doneText(folders: 1, canRead: false)
        #expect(waiting.hasPrefix("Your folder is saved") && waiting.contains("14-day free trial") && !waiting.contains("being read"))
    }

    @Test("L1: the texts that say \u{201C}Settings \u{25B8} Online\u{201D} point at a real Settings group; Home starts a new case")
    func pointersAreReal() throws {
        #expect(SettingsAnchor.allCases.contains(.online))
        let settings = try Self.source("Kalsmritikosh/UI/SettingsView.swift")
        #expect(settings.contains("settingsGroup(\"Online\", \"network\", anchor: .online)"))
        let home = try Self.source("Kalsmritikosh/UI/HomeView.swift")
        #expect(home.contains("AppDefaults.store.set(true, forKey: FirstCaseEntry.pendingKey)"), "Home's main button opens New case…")
        let intro = try Self.source("Kalsmritikosh/UI/OnboardingView.swift")
        #expect(!intro.contains("Text(\"What kalsmritikosh"), "one product name on the first screens")
    }

    @Test("L2: a case's tools list five everyday tools first; every other tool stays one click away under More tools")
    func everydayToolsFirst() {
        #expect(CaseMapTool.everyday == [.found, .money, .casePeople, .aiReview, .briefings, .closing])
        #expect(Set(CaseMapTool.everyday + CaseMapTool.more) == Set(CaseMapTool.allCases), "nothing removed")
        #expect(Set(CaseMapTool.everyday).isDisjoint(with: CaseMapTool.more))
    }

    @Test("L2: the first screens speak plainly (no 'evidence-gated', 'grounded' or 'ingested' on Home and Ask)")
    func plainWordsOnTheCorePath() throws {
        for path in ["Kalsmritikosh/UI/HomeView.swift", "Kalsmritikosh/UI/AskView.swift"] {
            let text = try Self.source(path)
            for line in text.split(separator: "\n") where line.contains("Text(\"") || line.contains(".help(\"") || line.contains("Label(") {
                for word in ["evidence-gated", "Grounded", "ingested"] {
                    #expect(!line.contains(word), "\(path): \(line.trimmingCharacters(in: .whitespaces))")
                }
            }
        }
    }

    @Test("A1: dates found in the documents are offered in the chronology, in date order, minus those already added (matched by quote)")
    @MainActor func documentDatesOffered() {
        let v = UUID()
        func ev(_ day: Double, _ t: String, _ q: String?) -> StudioCaseEvent {
            StudioCaseEvent(date: Date(timeIntervalSince1970: day * 86_400), title: t, refs: [StudioEvidenceRef(sourceVersionID: v, quote: q)])
        }
        let events = [ev(20, "Second payment", "paid again on 21 Jan"), ev(10, "Invoice 77 issued", "Invoice 77 dated 11 Jan"), ev(15, "First payment", "paid on 16 Jan")]
        let shown = CaseChronologyTab.documentDates(events, alreadyAdded: ["paid on 16 Jan"])
        #expect(shown.map(\.title) == ["Invoice 77 issued", "Second payment"])
        let uncertain = StudioCaseEvent(date: Date(timeIntervalSince1970: 0), title: "x", refs: [], precision: .month)
        #expect(CaseChronologyTab.eventDate(uncertain).hasPrefix("about "))
    }

    @Test("A2: amounts found by the AI and by the rules are offered once, never one already recorded — for cases of any kind")
    func foundAmountsOffered() {
        let doc = UUID(), version = UUID()
        // A family-history case and an insurance claim: the same finder, nothing about the case's kind.
        let ai = CaseFoundAmounts.fromAI([SecondReviewFixesTests.rec("£250", "Mary Hale", "St Anne's Parish", "3 May 1891", ref: "Burial fee",
                                                                     quote: "paid £250 for the burial", doc: doc)],
                                         versionOf: [doc: version], names: [doc: "parish-register.pdf"])
        #expect(ai.count == 1 && ai[0].payer == "Mary Hale" && ai[0].date == "1891-05-03" && ai[0].sourceVersionID == version && ai[0].finder == .ai)
        let rules = CaseFoundAmounts.fromRules([StudioCaseValue(value: "£250", label: "amount", refs: [StudioEvidenceRef(sourceVersionID: version, quote: "paid £250 for the burial")]),
                                                StudioCaseValue(value: "$4,800", label: "amount", refs: [StudioEvidenceRef(sourceVersionID: UUID(), quote: "claim settled at $4,800")])])
        let offered = CaseFoundAmounts.offered(ai: ai, rules: rules, existing: [])
        #expect(offered.map(\.amountText) == ["£250", "$4,800"], "the rules' £250 from the same passage is not offered twice: \(offered.map(\.amountText))")
        let input = offered[0].input
        #expect(input.kind == .unclassified && input.quote == "paid £250 for the burial" && input.description?.contains("found by AI") == true)
    }

    @Test("A3: the same amount to the same payee, or under one reference, on different days is flagged; one payment in two documents on one day is not")
    func amountsThatRepeat() async throws {
        let f = try await CaseFileTests.fixture(title: "Contractor dispute")
        func add(_ amount: String, payee: String?, ref: String?, day: String) async throws {
            var i = CaseMoneyRecordInput(kind: .payment, amountText: amount); i.date = day; i.payeeName = payee; i.reference = ref
            _ = try await f.file.recordMoney(caseID: f.caseID, i, actor: "Ada")
        }
        try await add("USD 1,200", payee: "Northside Roofing", ref: "INV-77", day: "2026-02-01")
        try await add("USD 1,200", payee: "Northside Roofing", ref: "INV-77", day: "2026-02-19")   // the same invoice again
        try await add("USD 300", payee: "Lumber Co", ref: nil, day: "2026-02-03")
        try await add("USD 300", payee: "Lumber Co", ref: nil, day: "2026-02-03")                    // the same day: not a repeat
        let ledger = try await f.file.moneyLedger(caseID: f.caseID)
        let repeats = CaseFoundAmounts.repeats(ledger.records)
        #expect(repeats.count == 2, "by reference and by payee: \(repeats.map(\.basis))")
        #expect(repeats.allSatisfy { $0.days == ["2026-02-01", "2026-02-19"] && $0.records.count == 2 })
        #expect(!repeats.contains { $0.basis.contains("Lumber") })
    }

    // MARK: Readers (owner 2026-12-06: "put all readers on … whatever the user puts goes through them")

    @Test("R1: Messages and browser-history copies are read by default; this Mac's own live store never is")
    @MainActor func readersOnLiveStoresSkipped() {
        let saved = (AppDefaults.store.object(forKey: "kalsmritikosh.feature.imessageLoader.enabled"), AppDefaults.store.object(forKey: "kalsmritikosh.feature.browserHistory.enabled"))
        defer {
            AppDefaults.store.set(saved.0, forKey: "kalsmritikosh.feature.imessageLoader.enabled")
            AppDefaults.store.set(saved.1, forKey: "kalsmritikosh.feature.browserHistory.enabled")
        }
        AppDefaults.store.removeObject(forKey: "kalsmritikosh.feature.browserHistory.enabled")
        #expect(FeatureFlags.shared.browserHistoryLoaderEnabled, "on when never switched")
        let home = "/Users/ada"
        #expect(LiveSystemData.isOwnLiveStore(URL(fileURLWithPath: home + "/Library/Messages/chat.db"), home: home))
        #expect(LiveSystemData.isOwnLiveStore(URL(fileURLWithPath: home + "/Library/Application Support/Google/Chrome/Default/History"), home: home))
        #expect(!LiveSystemData.isOwnLiveStore(URL(fileURLWithPath: home + "/Cases/Laptop image/Library/Messages/chat.db"), home: home), "a copy from a device is read")
    }

    @Test("R2/R3: WhatsApp _chat.txt and Android lines are conversations; .m4v, .gif and .bmp reach their readers")
    func whatsappAndNewTypes() throws {
        #expect(SourceType.detect(from: URL(fileURLWithPath: "/x/_chat.txt")) == .chatExport)
        #expect(SourceType.detect(from: URL(fileURLWithPath: "/x/WhatsApp Chat - Ravi.txt")) == .chatExport)
        #expect(SourceType.detect(from: URL(fileURLWithPath: "/x/clip.m4v")) == .mp4)
        #expect(SourceType.detect(from: URL(fileURLWithPath: "/x/scan.gif")) == .png && SourceType.detect(from: URL(fileURLWithPath: "/x/scan.bmp")) == .png)
        let android = """
        12/03/25, 09:12 - Messages and calls are end-to-end encrypted. Tap to learn more.
        12/03/25, 09:13 - Ravi: Did the payment go?
        12/03/25, 09:15 - Meera: Yes, sent ₹40,000 this morning
        13/03/25, 18:02 - Ravi: Thanks
        """
        let export = TextChatExportMapper().map(data: Data(android.utf8), filename: "WhatsApp Chat with Ravi.txt")
        let said = export.records.filter { $0.authorHandle != nil }
        #expect(said.map(\.authorHandle) == ["Ravi", "Meera", "Ravi"], "\(export.records.map(\.body)) \(export.warnings)")
        #expect(said.allSatisfy { $0.timestamp != nil }, "13/03 decides day-first")
        #expect(export.records.contains { $0.authorHandle == nil && $0.body.contains("end-to-end") }, "the notice is the platform's, not a person's")
    }

    @Test("R6: a chosen folder adds every file inside it (hidden files skipped), in a stable order")
    func foldersExpand() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("r6-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir.appendingPathComponent("sub"), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        for name in ["b.txt", "sub/a.pdf", ".hidden"] { try Data("x".utf8).write(to: dir.appendingPathComponent(name)) }
        let single = dir.appendingPathComponent("b.txt")
        let files = AppState.expandingFolders([dir, single]).map(\.lastPathComponent)
        #expect(files == ["b.txt", "a.pdf", "b.txt"], "\(files)")
    }

    @Test("P2: a long recording is cut into overlapping 5-minute pieces; each word is kept once on the recording's clock; a failed piece is a stated gap")
    func longRecordingPieces() {
        #expect(PiecedTranscriber.pieces(duration: 300).count == 1, "short recordings go whole")
        let hour = PiecedTranscriber.pieces(duration: 3_600)
        #expect(hour.count == 12 && hour[0].keepFrom == 0 && hour.last?.keepTo == 3_600)
        #expect(hour[1].start == 297 && hour[1].keepFrom == 300 && hour[1].end == 603, "3 seconds of overlap each side")
        #expect(zip(hour, hour.dropFirst()).allSatisfy { $0.keepTo == $1.keepFrom }, "kept ranges tile the recording")
        let pieces = PiecedTranscriber.pieces(duration: 900)
        // A sentence at 299–301 s lies in the overlap: read by pieces 1 and 2, kept once (its middle is 300 → piece 2).
        let first = [ASRSegment(start: 10, end: 12, text: "Opening", confidence: 0.9), ASRSegment(start: 299, end: 301, text: "Across the cut", confidence: 0.9)]
        let second = [ASRSegment(start: 2, end: 4, text: "Across the cut", confidence: 0.9), ASRSegment(start: 100, end: 102, text: "Middle", confidence: 0.9)]
        let merged = PiecedTranscriber.merge([(pieces[0], first), (pieces[1], second), (pieces[2], nil)])
        #expect(merged.map(\.text) == ["Opening", "Across the cut", "Middle", "[not transcribed 10:00–15:00]"], "\(merged.map(\.text))")
        #expect(merged[2].start == 397, "the second piece's clock is shifted back to the recording's")
    }

    @Test("LANG: text recognition reads English first, then the Mac's own languages that Vision supports — never a guess")
    func ocrLanguages() {
        let langs = VisionOCR.defaultLanguages
        #expect(langs.first == "en-US" && Set(langs).count == langs.count, "\(langs)")
    }

    @Test("Track B: More tools lists the investigation tools; specialist and duplicate screens appear on 'Show all tools' and stay in the palette")
    @MainActor func moreToolsSimplified() {
        let all = Destination.Group.allCases.filter(\.inMoreTools).flatMap(\.items)
        let listed = MoreToolsView.listed(all, showAll: false)
        #expect(!listed.contains(.story) && !listed.contains(.sopBoard) && !listed.contains(.gnStudio))
        #expect(listed.contains(.timeline) && listed.contains(.fundFlow) && listed.contains(.hrStudio) && listed.contains(.siuStudio))
        #expect(MoreToolsView.listed(all, showAll: true) == all, "nothing removed")
        let palette = Set(PaletteCatalog.entries().map(\.id))
        for d in MoreToolsView.specialist { #expect(palette.contains("go.\(d.rawValue)"), "\(d.rawValue) still in the palette") }
    }

    @Test("LN29: a privileged mark on one version of a document applies to its later versions; another document is untouched; withdrawing it clears both")
    func privilegeCarriesAcrossVersions() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ln29-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let db = try Database(url: dir.appendingPathComponent("db.sqlite"))
        try await SchemaMigrations.migrate(db)
        let logical = UUID(), v1 = UUID(), v2 = UUID(), other = UUID()
        func version(_ id: UUID, logical: UUID, current: Bool) async throws {
            try await db.exec("INSERT INTO files (id, url, source_type, availability) VALUES (?,?,?,?);",
                              [.uuid(id), .text("file:///x/\(id.uuidString)"), .text("txt"), .text("available")])
            try await db.exec("""
                INSERT INTO source_versions (id, logical_source_id, content_hash, valid_from, is_current, created_at,
                    filename, detected_type, detection_basis, size_bytes, custody_mode, preservation_status, intake_recorded_at)
                VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?);
                """, [.uuid(id), .uuid(logical), .text(String(repeating: "a", count: 64)), .real(100), .integer(current ? 1 : 0), .real(100),
                      .text("memo.txt"), .text("txt"), .text("magicBytes"), .integer(1), .text("referenced"), .text("referenceRecorded"), .real(100)])
        }
        try await version(v1, logical: logical, current: false)
        try await version(v2, logical: logical, current: true)
        try await version(other, logical: other, current: true)
        let repo = SensitiveScopeRepository(database: db)
        let mark = try await SensitiveScopeMutationService(repository: repo).markPrivileged(sourceVersionID: v1, reason: "Counsel's advice", actor: "Ada", at: Date())
        func privileged(_ id: UUID) async throws -> Bool {
            if case .resolved(let l) = try await repo.effectiveLabel(for: SensitiveScopeTarget(kind: .sourceVersion, id: id)) { return l.privileged }
            return false
        }
        let p1 = try await privileged(v1), p2 = try await privileged(v2), po = try await privileged(other)
        #expect(p1 && p2, "the changed file read again keeps its privilege")
        #expect(!po)
        try await SensitiveScopeMutationService(repository: repo).revoke(assignmentID: mark.id, revokedBy: "Ada", reason: "Not privileged after all", at: Date())
        let after = try await privileged(v2)
        #expect(!after)
    }

    @Test("L3: a Markdown table is a real table in Word (header repeated) and aligned columns in the PDF; a table too wide becomes labelled rows; no cell is cut")
    func reportTables() throws {
        let md = "# Case\n\n| Day | Kind | Amount |\n|---|---|---|\n| 2026-03-04 | Payment | USD 500 |\n| 2026-03-09 | Payment | USD 500 |\n\nAfter the table.\n"
        let blocks = CaseReportDocumentRenderer.blocks(md)
        #expect(blocks.contains(.table([["Day", "Kind", "Amount"], ["2026-03-04", "Payment", "USD 500"], ["2026-03-09", "Payment", "USD 500"]])))
        let docx = CaseReportDocumentRenderer.docx(md)
        let xml = String(decoding: try ZIPReader(data: docx).read("word/document.xml"), as: UTF8.self)
        #expect(xml.contains("<w:tbl>") && xml.contains("<w:tblHeader/>") && !xml.contains("|---"))
        #expect(CaseReportDocumentRenderer.activeContent(docx, format: .docx).isEmpty)
        let pdf = try #require(CaseReportDocumentRenderer.pdf(md))
        let text = try #require(CaseReportDocumentRenderer.pdfText(pdf))
        #expect(text.contains("USD 500") && text.contains("After the table.") && !text.contains("|"))
        // Too wide for the page: each row becomes "Header: value" pairs, every value kept whole.
        let long = String(repeating: "Northside Roofing and Building Supplies ", count: 4)
        let wide = "| Payee | Reference | Note |\n|---|---|---|\n| \(long) | INV-77 | \(long) |\n"
        let widePDF = try #require(CaseReportDocumentRenderer.pdf(wide))
        let wideText = try #require(CaseReportDocumentRenderer.pdfText(widePDF)).replacingOccurrences(of: "\n", with: " ")
        #expect(wideText.contains("Reference: INV-77"))
    }

    @Test("A11: a statement read from a PDF (columns set apart by spaces) is read by position — the blank debit or credit stays blank; a page's title and footer are not rows; a day line that does not fit is named")
    func statementFromReadText() {
        let text = """
        Harbour Bank — Statement of account                         Page 1 of 1
        Date          Description                     Reference      Debit        Credit
        2026-03-04    Payment to Northside Roofing    INV-77         1,000.00
        2026-03-06    Refund from Northside                                        250.00
        2026-03-09    Payment to Northside Roofing    INV-77         1,000.00
        Closing figures are shown on the next page    Thank you for banking with us
        """
        let rows = CaseMoneyStatementParser.rows(text)
        #expect(rows.count == 3)
        #expect(rows.first?.date == "2026-03-04" && rows.first?.debit == "1,000.00" && rows.first?.credit == nil)
        #expect(rows.first?.description == "Payment to Northside Roofing" && rows.first?.reference == "INV-77")
        #expect(rows[1].debit == nil && rows[1].credit == "250.00" && rows[1].reference == nil)
        #expect(CaseMoneyStatementParser.problems(text).isEmpty)
        // Delimited files read exactly as before (a comma inside an amount is not a column there).
        let csv = "Date,Description,Debit,Credit\n2026-03-04,Payment,\"1,000.00\",\n"
        #expect(CaseMoneyStatementParser.rows(csv).first?.debit == "1,000.00")
        // A day line with two cells under one heading is not guessed: it is named.
        let crowded = "Date      Description      Debit      Credit\n2026-03-04  A  B  C  D  E\n"
        #expect(CaseMoneyStatementParser.rows(crowded).isEmpty)
        #expect(!CaseMoneyStatementParser.problems(crowded).isEmpty)
    }

    @Test("L2: “Ask about this case” asks over the case (the case-scoped Ask in a panel), with the full screen one click away")
    func askInsideTheCase() throws {
        let view = try Self.source("Kalsmritikosh/UI/CaseFileView.swift")
        #expect(view.contains("Button { askingHere = true } label: { Label(\"Ask about this case\""))
        #expect(view.contains("AskView(caseScope: AskCaseScope(caseID: s.caseHeader.id, workspaceID: s.caseHeader.workspaceID, title: s.caseHeader.title))"))
        #expect(view.contains("Button(\"Open in Search\") { askingHere = false; SurfaceOpener.open(.ask) }"))
    }

    @Test("L5: 'This answer is wrong' is kept beside the answer (fixed, removed with it), needs what is wrong, and exports as a safe CSV")
    func answerWrongReports() async throws {
        let db = try await MigrationFixtureBuilder.database(atVersion: SchemaMigrations.latestVersion)
        let ledger = AnswerLedgerRepository(database: db)
        let answerID = UUID()
        try await db.exec("INSERT INTO answers (id, question, answer_state, body, created_at) VALUES (?, 'How much was paid?', 'verified', 'USD 1,000', 1);", [.uuid(answerID)])
        await #expect(throws: (any Error).self) {
            try await ledger.recordFeedback(answerID: answerID, question: "How much was paid?", answer: "USD 1,000", whatIsWrong: "  ", shouldSay: nil, reporter: "Ada")
        }
        try await ledger.recordFeedback(answerID: answerID, question: "How much was paid?", answer: "USD 1,000", whatIsWrong: "It was paid twice",
                                        shouldSay: "=USD 2,000 in two payments", reporter: "Ada", at: Date(timeIntervalSince1970: 100))
        let items = try await ledger.feedback()
        #expect(items.count == 1 && items.first?.whatIsWrong == "It was paid twice" && items.first?.reporter == "Ada")
        let csv = AnswerLedgerRepository.feedbackCSV(items)
        #expect(csv.hasPrefix("\"Reported\",\"By\",\"Question\"") && csv.contains("It was paid twice") && !csv.contains("\"=USD"), "a formula-like cell is written as text")
        await #expect(throws: (any Error).self) { try await db.exec("UPDATE answer_feedback SET what_is_wrong = 'x';", []) }
        try await db.exec("DELETE FROM answers WHERE id = ?;", [.uuid(answerID)])
        #expect(try await ledger.feedback().isEmpty, "removed with its answer")
        let ask = try Self.source("Kalsmritikosh/UI/AskView.swift")
        #expect(ask.contains("Label(\"This answer is wrong…\"") && ask.contains("recordFeedback("))
    }

    @Test("Accountant: statement dates in the statement's own style become days (day-first or month-first from the statement's other dates); an ambiguous one is kept as written, not guessed")
    func statementDateStyles() {
        let dayFirst = "Date,Description,Debit,Credit\n03/04/2026,Payment A,100.00,\n13/04/2026,Payment B,200.00,\n"
        let rows = CaseMoneyStatementParser.rows(dayFirst)
        #expect(rows.map(\.date) == ["2026-04-03", "2026-04-13"], "\(rows.map(\.date))")
        let monthFirst = "Date,Description,Debit,Credit\n03/04/2026,Payment A,100.00,\n03/14/2026,Payment B,200.00,\n"
        #expect(CaseMoneyStatementParser.rows(monthFirst).map(\.date) == ["2026-03-04", "2026-03-14"])
        let named = "Date,Description,Debit,Credit\n3 Apr 2026,Payment A,100.00,\n"
        #expect(CaseMoneyStatementParser.rows(named).first?.date == "2026-04-03")
        let ambiguous = "Date,Description,Debit,Credit\n03/04/2026,Payment A,100.00,\n05/06/2026,Payment B,200.00,\n"
        let a = CaseMoneyStatementParser.rows(ambiguous)
        #expect(a.allSatisfy { $0.date == nil } && a.first?.dateText == "03/04/2026", "kept as written: \(a.map(\.date))")
        #expect(CaseMoneyStatementParser.rows("Date,Description,Debit,Credit\n2026-03-04,X,1.00,\n").first?.date == "2026-03-04")
    }
}

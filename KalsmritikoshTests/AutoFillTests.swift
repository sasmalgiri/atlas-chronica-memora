//
//  AutoFillTests.swift
//  KalsmritikoshTests
//
//  Owner 2026-12-06 — "Auto-fill this case": one press puts what was found in the case's documents into the chronology and
//  Money, each item marked until accepted; a run is undone through the records' own withdraw; nothing is added twice.
//  Runs the real app (booted on a temporary ledger) without AI, so the app's own rules are what is found.
//

import Foundation
import Testing
@testable import Kalsmritikosh

@Suite("Auto-fill this case", .serialized)
struct AutoFillTests {

    @Test("One press fills the chronology and Money from the case's documents, marked not reviewed; a second press adds nothing twice; accept keeps an item through undo; undo withdraws the rest; the report prints the mark", .timeLimit(.minutes(10)))
    func autoFillAcceptUndo() async throws {
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent("autofill-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: temp) }
        let state = await AppState(bookmarks: BookmarkStore(ephemeral: true))
        await state.boot(databaseURL: temp.appendingPathComponent("af.sqlite"))
        guard case .ready = await state.phase, let ingest = await state.ingest, let db = await state.database,
              let sources = await state.workspaceSourceCoordinator, let cases = await state.investigationCases,
              let intake = await state.investigationWorkspaceIntake, let files = await state.caseFiles else {
            Issue.record("AppState did not boot"); await state.shutdown(); return
        }
        let doc = temp.appendingPathComponent("payments-memo.txt")
        try """
        Payments memo

        On 4 March 2026 Harbour Supplies Ltd paid Northside Roofing Ltd USD 1,000 for invoice INV-77.
        On 9 March 2026 Harbour Supplies Ltd paid Northside Roofing Ltd USD 1,000 again for invoice INV-77.
        On 12 March 2026 the finance team noticed the second payment.
        """.write(to: doc, atomically: true, encoding: .utf8)
        let file = try await ingest.ingest(fileAt: doc).fileRecord.id
        let now = Date(), ws = UUID()
        try await db.exec("INSERT INTO workspaces (id, title, created_at, updated_at) VALUES (?,?,?,?);",
                          [.uuid(ws), .text("Paid twice"), .real(now.timeIntervalSince1970), .real(now.timeIntervalSince1970)])
        try await sources.addSources([file], to: ws, at: now)
        let c = try await cases.createCase(workspaceID: ws, title: "Paid twice", actor: "Ada", at: now)
        _ = try await intake.includeWorkspaceSources(caseID: c.id, actor: "Ada", at: now)

        // The AI's case picture, as its write tools store it (quote-checked records of the case's document). Without AI the
        // app finds no events, people or amounts by itself (owner 2026-11-18, AI-first), so the picture is what auto-fill uses.
        let object = try #require(try await db.query("SELECT id FROM knowledge_objects WHERE file_id = ?;", [.uuid(file)]).first?.uuid(0))
        let ai = CaseAIRecordRepository(database: db)
        try await ai.record(caseID: c.id, [
            CaseAIRecord(kind: .event, text: "Harbour Supplies paid Northside Roofing USD 1,000 for invoice INV-77", dateText: "4 March 2026",
                         quote: "On 4 March 2026 Harbour Supplies Ltd paid Northside Roofing Ltd USD 1,000 for invoice INV-77.", document: object, origin: "picture"),
            CaseAIRecord(kind: .event, text: "The finance team noticed the second payment", dateText: "12 March 2026",
                         quote: "On 12 March 2026 the finance team noticed the second payment.", document: object, origin: "picture"),
            CaseAIRecord(kind: .entity, text: "Northside Roofing Ltd", entityType: "person", role: "supplier paid twice",
                         quote: "Northside Roofing Ltd USD 1,000", document: object, origin: "picture"),
            CaseAIRecord(kind: .fact, text: "Harbour Supplies paid Northside Roofing USD 1,000", entityType: CaseAIRecord.moneyType, role: "payment",
                         dateText: "2026-03-09", from: "Harbour Supplies Ltd", to: "Northside Roofing Ltd", relation: "USD 1,000",
                         quote: "On 9 March 2026 Harbour Supplies Ltd paid Northside Roofing Ltd USD 1,000 again for invoice INV-77.", document: object, origin: "picture")])
        // One press.
        let first = try await state.autoFillCase(caseID: c.id, actor: "Ada").get()
        #expect(first.chronology == 2 && first.people == 1 && first.money == 1, "\(first.summary)")
        #expect(first.aiNote?.contains("AI is not set up") == true, "the notice says no new AI reading was made: \(first.summary)")
        let repo = CaseAutoFillRepository(database: db)
        let items = try await repo.items(caseID: c.id)
        #expect(items.count == first.added && items.allSatisfy { !$0.isAccepted })
        let journal = try await files.file.journal(caseID: c.id, kind: .chronology)
        #expect(journal.count == first.chronology)

        // The report marks every auto-filled chronology entry until it is accepted.
        let snapshot = try #require(try await files.snapshot(caseID: c.id, custody: []))
        #expect(snapshot.autoFilledPending == Set(items.map(\.recordID)))
        let report = CaseFileDocuments.caseFileReport(snapshot, by: "Ada")
        #expect(report.contains(CaseAutoFillMark.pending))
        #expect(report.contains("added by “Auto-fill this case” and not yet reviewed"))

        // A second press adds nothing twice.
        let second = try await state.autoFillCase(caseID: c.id, actor: "Ada").get()
        #expect(second.added == 0, "\(second.summary)")

        // Accept one item; undo the first run: the accepted item stays, the rest are withdrawn.
        let kept = try #require(items.first)
        try await repo.accept(caseID: c.id, itemIDs: [kept.id], by: "Ada")
        let runID = try #require(first.runID)
        let withdrawn = try await state.undoAutoFill(caseID: c.id, runID: runID, actor: "Ada").get()
        #expect(withdrawn == items.count - 1)
        #expect(try await repo.items(caseID: c.id).isEmpty, "an undone run's items are no longer listed")
        #expect(try await repo.runs(caseID: c.id).first { $0.id == runID }?.isUndone == true)
        let after = try await files.file.journal(caseID: c.id, kind: .chronology)
        let people = try await files.file.people(caseID: c.id)
        let money = try await files.file.moneyLedger(caseID: c.id).records.filter(\.isActive)
        let left = Set(after.map(\.id) + people.map(\.id) + money.map(\.id))
        #expect(left == [kept.recordID], "only the accepted item stays after the undo: \(after.count) entries, \(people.count) people, \(money.count) money")
        await state.shutdown()
    }

    @Test("The per-case switch is off by default and remembered per case")
    func switchPerCase() {
        let d = UserDefaults(suiteName: "autofill-\(UUID().uuidString)") ?? .standard
        let a = UUID(), b = UUID()
        #expect(!AppState.autoFillsOnNewDocuments(caseID: a, defaults: d))
        AppState.setAutoFillOnNewDocuments(true, caseID: a, defaults: d)
        #expect(AppState.autoFillsOnNewDocuments(caseID: a, defaults: d) && !AppState.autoFillsOnNewDocuments(caseID: b, defaults: d))
        AppState.setAutoFillOnNewDocuments(false, caseID: a, defaults: d)
        #expect(!AppState.autoFillsOnNewDocuments(caseID: a, defaults: d))
    }
}

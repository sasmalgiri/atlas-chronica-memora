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
        #expect(CaseMapTool.everyday == [.money, .casePeople, .aiReview, .briefings, .closing])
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
}

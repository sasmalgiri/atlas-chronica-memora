//
//  L4CheckerFixesTests.swift
//  KalsmritikoshTests
//
//  Lovable programme L4 "Trust on real-shaped data" (2026-12-07) — the checker and money items left open by FAIR12-LIVE and
//  the deep dive of 2026-12-02, each pinned here and measured on the same recorded replies (docs/evidence/L4_CHECKER_FIXES.md):
//  • harbor: a ledger posting that names its own expense account as the payer ("6420 Consulting fees → Bluewater", no
//    currency, 2026-03-04) is the banks' "$180,000 … 13 Mar" payment under the same code, counted once; with no currency
//    named in the case and one unclear symbol ("$"), the bare amounts are in that currency (one kept sum, not two buckets).
//

import Foundation
import Testing
@testable import Kalsmritikosh

@Suite("L4 — harbor ledger payer and the case's one unclear currency")
struct L4CheckerFixesTests {
    typealias C = VerifiedAnswerComposer

    static func rec(_ amount: String, _ from: String, _ to: String, _ date: String, ref: String? = nil, quote: String, doc: UUID) -> CaseAIRecord {
        CaseAIRecord(kind: .fact, text: "\(from) → \(to): \(amount) (payment)" + (ref.map { ", ref \($0)" } ?? ""), entityType: CaseAIRecord.moneyType, role: "payment",
                     dateText: date, from: from, to: to, relation: amount, quote: quote, document: doc, origin: "picture")
    }

    @Test("Harbor: the ledger's expense-account posting (no currency, 9 days earlier) is the banks' coded payment — counted once")
    func harborLedgerPayer() throws {
        let payerBank = UUID(), payeeBank = UUID(), email = UUID(), ledger = UUID()
        let records = [
            Self.rec("180,000.00", "DEEPLINE DREDGING INC", "BLUEWATER MARINE CONSULTING LLC", "13 Mar", ref: "BMC-0311",
                     quote: "13 Mar Wire in — DEEPLINE DREDGING INC — BMC-0311 180,000.00 181,250.00", doc: payeeBank),
            Self.rec("180000.00", "Deepline Dredging Inc.", "BLUEWATER MARINE CONSULTING LLC", "2026-03-13", ref: "BMC-0311",
                     quote: "2026-03-13,Outgoing wire - BLUEWATER MARINE CONSULTING LLC - BMC-0311,Harbor Federal ****0092,180000.00", doc: payerBank),
            Self.rec("$180,000", "Deepline Dredging Inc.", "Bluewater Marine Consulting", "Fri, 13 Mar 2026 16:42:10 -0500", ref: "BMC-0311",
                     quote: "We sent the survey advisory fee of $180,000 against your invoice BMC-0311 today", doc: email),
            Self.rec("180000.00", "6420 Consulting fees", "Bluewater Marine Consulting LLC", "2026-03-04", ref: "BMC-0311",
                     quote: "2026-03-04,AP-0519,6420 Consulting fees,Bluewater Marine Consulting LLC,BMC-0311,Survey advisory,180000.00,", doc: ledger)]
        let flows = CaseAIUnderstanding.partyFlows(records)
        let bluewater = try #require(flows.first { $0.names.contains("BLUEWATER MARINE CONSULTING LLC") })
        #expect(bluewater.inTotals.values.reduce(0, +) == 180_000, "\(bluewater.inTotals)")
        let deepline = try #require(flows.first { $0.names.contains("DEEPLINE DREDGING INC") })
        #expect(deepline.outTotals.values.reduce(0, +) == 180_000, "\(deepline.outTotals)")
        // The ledger's own account is not left as a payer of a second 180,000.
        #expect(flows.first { $0.names.contains("6420 Consulting fees") }?.outTotals.values.reduce(0, +) ?? 0 == 0)
        // The bare amounts out of the account are in the case's one (unclear) currency: one sum kept, not two buckets.
        let out = records + [
            Self.rec("95,000.00", "BLUEWATER MARINE CONSULTING LLC", "OKAFOR FAMILY TRUST", "18 Mar",
                     quote: "18 Mar Wire out — OKAFOR FAMILY TRUST — First Coastal Bank ****5528 95,000.00 86,250.00", doc: payeeBank),
            Self.rec("60,000.00", "BLUEWATER MARINE CONSULTING LLC", "DEEPLINE DREDGING INC", "20 Mar", ref: "CN-01",
                     quote: "20 Mar Wire out — DEEPLINE DREDGING INC — ****7731 — CN-01 60,000.00 26,250.00", doc: payeeBank)]
        let kept = try #require(CaseAIUnderstanding.partyFlows(out).first { $0.names.contains("BLUEWATER MARINE CONSULTING LLC") })
        #expect(kept.keptTotals.count == 1 && kept.keptTotals.values.first == 25_000, "\(kept.keptTotals)")
        // Different codes stay two payments, and a posting further apart than the ledger's posting window stays apart.
        let other = [records[1], Self.rec("180000.00", "6420 Consulting fees", "Bluewater Marine Consulting LLC", "2026-03-04", ref: "BMC-0312",
                                          quote: "2026-03-04,AP-0519,6420 Consulting fees,Bluewater,BMC-0312,180000.00", doc: ledger)]
        #expect(try #require(CaseAIUnderstanding.partyFlows(other).first { $0.names.contains("BLUEWATER MARINE CONSULTING LLC") }).inTotals.values.reduce(0, +) == 360_000)
        let far = [records[1], Self.rec("180000.00", "6420 Consulting fees", "Bluewater Marine Consulting LLC", "2026-02-20", ref: "BMC-0311",
                                        quote: "2026-02-20,AP-0519,6420 Consulting fees,Bluewater,BMC-0311,180000.00", doc: ledger)]
        #expect(try #require(CaseAIUnderstanding.partyFlows(far).first { $0.names.contains("BLUEWATER MARINE CONSULTING LLC") }).inTotals.values.reduce(0, +) == 360_000)
    }
}

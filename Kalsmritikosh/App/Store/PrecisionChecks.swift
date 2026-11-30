//
//  PrecisionChecks.swift
//  Kalsmritikosh
//
//  Owner decision 2026-11-30 — how much extra AI checking an answer gets, by plan.
//
//  • standard (every AI plan, and your own key): the independent second AI reading and the AI decision run only on
//    RISKY answers (a conflict, a sum or comparison, "the documents don't say", a withheld conclusion, dropped
//    statements); pages are read by the AI as images only where the Mac read them poorly (scans, garbled or empty text).
//  • full (the Highest Precision plan): the second reading and the decision run on EVERY answer, and every page of every
//    document is read by the AI as an image.
//
//  The level only decides how much is SENT; every result still passes the app's quote and number checks.
//

import Foundation

public nonisolated enum PrecisionChecks {
    public enum Level: String, Sendable, Equatable {
        case standard, full
    }

    /// The level for this Mac now: full only on the verified Highest Precision plan.
    public static var level: Level {
        if let o = override { return o }
        return AICreditMeter.verifiedTier?.fullPrecisionChecks == true ? .full : .standard
    }

    /// A task-local level (tests, and the eval harness measuring both levels on the same cases).
    @TaskLocal public static var override: Level?
}

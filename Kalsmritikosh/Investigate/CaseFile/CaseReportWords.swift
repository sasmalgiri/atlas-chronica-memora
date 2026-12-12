//
//  CaseReportWords.swift
//  Kalsmritikosh
//
//  Export language (CS5 follow-up) — the case report's enumerated words (stage, severity, triage decision, how a matter
//  arrived, evidence stance, the passage check, a carried item's review state) in the report's own language
//  (`CaseReportText`: the export language while issued, English otherwise). The English is each type's own `label`, so
//  a report that is not issued reads exactly as before.
//

import Foundation

nonisolated enum CaseReportWords {
    static func stage(_ s: CaseStage) -> String {
        switch s {
        case .intake: return CaseReportText.text("report.stage.intake", "Intake")
        case .triage: return CaseReportText.text("report.stage.triage", "Triage")
        case .open: return CaseReportText.text("report.stage.open", "Open")
        case .inProgress: return CaseReportText.text("report.stage.inProgress", "In progress")
        case .onHold: return CaseReportText.text("report.stage.onHold", "On hold")
        case .findings: return CaseReportText.text("report.stage.findings", "Findings")
        case .closed: return CaseReportText.text("report.stage.closed", "Closed")
        case .declined: return CaseReportText.text("report.stage.declined", "Declined")
        case .referred: return CaseReportText.text("report.stage.referred", "Referred")
        }
    }

    static func severity(_ s: CaseSeverity) -> String {
        switch s {
        case .low: return CaseReportText.text("report.severity.low", "Low")
        case .medium: return CaseReportText.text("report.severity.medium", "Medium")
        case .high: return CaseReportText.text("report.severity.high", "High")
        case .critical: return CaseReportText.text("report.severity.critical", "Critical")
        }
    }

    static func triage(_ d: CaseTriageDecision) -> String {
        switch d {
        case .accept: return CaseReportText.text("report.triage.accept", "Accept")
        case .decline: return CaseReportText.text("report.triage.decline", "Decline")
        case .refer: return CaseReportText.text("report.triage.refer", "Refer")
        }
    }

    static func channel(_ c: CaseIntakeChannel) -> String {
        switch c {
        case .hotline: return CaseReportText.text("report.channel.hotline", "Hotline")
        case .email: return CaseReportText.text("report.channel.email", "Email")
        case .web: return CaseReportText.text("report.channel.web", "Web form")
        case .referral: return CaseReportText.text("report.channel.referral", "Referral")
        case .walkIn: return CaseReportText.text("report.channel.walkIn", "In person")
        case .letter: return CaseReportText.text("report.channel.letter", "Letter")
        case .audit: return CaseReportText.text("report.channel.audit", "Audit finding")
        case .media: return CaseReportText.text("report.channel.media", "Media report")
        case .selfInitiated: return CaseReportText.text("report.channel.selfInitiated", "Self-initiated")
        case .other: return CaseReportText.text("report.channel.other", "Other")
        }
    }

    static func stance(_ s: GridStance) -> String {
        switch s {
        case .supports: return CaseReportText.text("report.stance.supports", "Supports")
        case .contradicts: return CaseReportText.text("report.stance.contradicts", "Contradicts")
        case .neutral: return CaseReportText.text("report.stance.neutral", "Neutral")
        }
    }

    /// The app's check beside a quotation. An unverified link's reason is the verifier's own record and stays as recorded.
    static func support(_ s: CaseEvidenceSupport) -> String {
        switch s {
        case .documentary: return CaseReportText.text("report.support.documentary", "verified passage")
        case .exhibit(let n): return CaseReportText.format("report.support.exhibit", "exhibit %@", n)
        case .note: return CaseReportText.text("report.support.note", "investigator's note")
        case .unverified(let why): return CaseReportText.format("report.support.unverified", "unverified — %@", why)
        }
    }

    static func carried(_ r: CarriedReviewState) -> String {
        switch r {
        case .accepted: return CaseReportText.text("report.carried.accepted", "accepted on review")
        case .completed: return CaseReportText.text("report.carried.completed", "completed result")
        case .undecided: return CaseReportText.text("report.carried.undecided", "provisional — not yet decided on review")
        case .rejected: return CaseReportText.text("report.carried.rejected", "rejected on review")
        }
    }
}

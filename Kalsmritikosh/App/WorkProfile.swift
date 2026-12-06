//
//  WorkProfile.swift
//  Kalsmritikosh
//
//  Owner 2026-12-06: "let we have a persona chooser and subject chooser … for each persona and subject … a dedicated path so
//  when each persona choose it will fill by the required and their known environment like they do their work everyday".
//  One persona (the person's profession) and one subject (what the case is about) replace the three overlapping choices the
//  app had (the sidebar focus, the Professional Jobs profession, onboarding's "What are you investigating?"). Choosing them
//  writes those older settings too, so every screen that reads them follows; a person who chose before keeps their choice
//  (mapped from the older settings on first read).
//
//  The persona brings the person's everyday world: their own word for a case, the case tools they use daily (listed first),
//  their usual outputs, and what auto-fill also does for them (a lawyer's exhibit list). The subject brings the work plan:
//  the case template (plan, tasks with due dates, starter issues) — the same templates as before.
//

import Foundation

public nonisolated enum WorkPersona: String, CaseIterable, Identifiable, Sendable {
    case investigator, lawyer, journalist, researcher, siu, forensicAccountant, compliance, genealogist, individual, contentCreator
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .investigator: return "Investigator"
        case .lawyer: return "Lawyer or litigation support"
        case .journalist: return "Journalist or fact-checker"
        case .researcher: return "Researcher"
        case .siu: return "Insurance investigator (SIU)"
        case .forensicAccountant: return "Forensic accountant"
        case .compliance: return "Compliance or HR"
        case .genealogist: return "Genealogist"
        case .individual: return "Someone sorting out their own matter"
        case .contentCreator: return "Writer or content creator"
        }
    }

    /// Their working day, in their words (shown under the title).
    public var everyday: String {
        switch self {
        case .investigator: return "Interviews, evidence, a chronology and a report that holds up — with custody of every source."
        case .lawyer: return "Matters, chronologies, exhibit bundles and privilege — facts tied to the page they come from."
        case .journalist: return "Claims checked against sources, people named correctly, right of reply recorded."
        case .researcher: return "What the papers and data actually say, with every quote traceable."
        case .siu: return "Claim files, red flags, recorded statements and a referral that stands up."
        case .forensicAccountant: return "Money traced through statements and ledgers, every figure with its schedule."
        case .compliance: return "Complaints and policy breaches handled fairly, decided on the record, with corrective actions."
        case .genealogist: return "Who is who across records, proven step by step."
        case .individual: return "Your own dispute — a claim, a deposit, a job — your papers put in order."
        case .contentCreator: return "Research for a piece, with the sources behind every line."
        }
    }

    /// Their own word for a case.
    public var caseWord: String {
        switch self {
        case .lawyer: return "matter"
        case .journalist: return "story"
        case .researcher, .contentCreator: return "project"
        case .siu: return "claim"
        case .forensicAccountant: return "engagement"
        case .genealogist: return "research case"
        case .individual: return "file"
        case .investigator, .compliance: return "case"
        }
    }

    /// What they usually hand over at the end — each a real export of the case (Case ▸ Your outputs).
    public var outputs: [WorkOutput] {
        switch self {
        case .investigator, .siu: return [.caseReport, .exhibitList, .custodyReport]
        case .lawyer: return [.caseReport, .exhibitList, .privilegeLog]
        case .forensicAccountant, .genealogist: return [.caseReport, .exhibitList]
        case .compliance, .journalist: return [.caseReport, .caseLog]
        case .researcher, .individual, .contentCreator: return [.caseReport]
        }
    }

    /// The case report in their words.
    public var reportName: String {
        switch self {
        case .lawyer: return "Matter report"
        case .journalist: return "Story verification file"
        case .researcher, .contentCreator: return "Research report"
        case .siu: return "Claim file report"
        case .forensicAccountant: return "Engagement report"
        case .compliance: return "Investigation report"
        case .genealogist: return "Proof report"
        case .individual: return "My file"
        case .investigator: return "Case file report"
        }
    }

    /// The subject a new case of theirs starts with (they can choose another).
    public var defaultSubject: String {
        switch self {
        case .investigator: return "internal"
        case .lawyer: return "litigation"
        case .journalist: return "story"
        case .researcher: return "research"
        case .siu: return "insurance"
        case .forensicAccountant: return "financial"
        case .compliance: return "workplace"
        case .genealogist: return "lineage"
        case .individual: return "personal"
        case .contentCreator: return "story"
        }
    }

    /// Auto-fill also gives each case document an exhibit number (the lawyer's bundle).
    public var autoFillNumbersExhibits: Bool { self == .lawyer }

    /// The Professional Jobs profession behind this persona.
    public var applicationID: ApplicationDefinitionID {
        switch self {
        case .investigator: return InvestigatorPersonaPackage.applicationID
        case .lawyer: return LawyerPersonaPackage.applicationID
        case .journalist: return JournalistPersonaPackage.applicationID
        case .researcher: return ResearcherPersonaPackage.applicationID
        case .siu: return SIUPersonaPackage.applicationID
        case .forensicAccountant: return ForensicAccountantPersonaPackage.applicationID
        case .compliance: return CompliancePersonaPackage.applicationID
        case .genealogist: return GenealogistPersonaPackage.applicationID
        case .individual: return IndividualPersonaPackage.applicationID
        case .contentCreator: return ContentCreatorPersonaPackage.applicationID
        }
    }

    /// The sidebar focus the older setting used (legal, investigation, journalism, research, general).
    public var sidebarFocus: String {
        switch self {
        case .lawyer: return "legal"
        case .investigator, .siu, .compliance, .forensicAccountant: return "investigation"
        case .journalist: return "journalism"
        case .researcher, .genealogist: return "research"
        case .individual, .contentCreator: return "general"
        }
    }

    public init?(applicationID: ApplicationDefinitionID) {
        guard let p = Self.allCases.first(where: { $0.applicationID == applicationID }) else { return nil }
        self = p
    }

    /// The persona an older sidebar focus most likely meant.
    public init?(sidebarFocus: String) {
        switch sidebarFocus {
        case "legal": self = .lawyer
        case "investigation": self = .investigator
        case "journalism": self = .journalist
        case "research": self = .researcher
        case "general": self = .individual
        default: return nil
        }
    }
}

/// The case's exports a persona hands over (all existing exports of the case file).
public nonisolated enum WorkOutput: String, CaseIterable, Sendable {
    case caseReport, exhibitList, custodyReport, caseLog, privilegeLog
    public func label(for persona: WorkPersona) -> String {
        switch self {
        case .caseReport: return persona.reportName + " (PDF)"
        case .exhibitList: return "Exhibit list"
        case .custodyReport: return "Custody report"
        case .caseLog: return "Case log"
        case .privilegeLog: return "Privilege log"
        }
    }
}

public nonisolated enum WorkProfile {
    public static let personaKey = "kalsmritikosh.profile.persona"
    public static let subjectKey = "kalsmritikosh.profile.subject"
    // The older settings, still read by the screens that predate this one.
    static let focusKey = "kalsmritikosh.persona"
    static let professionKey = "kalsmritikosh.investigationPersona"
    static let jobsProfessionKey = "kalsmritikosh.jobs.lastPersona"

    /// The personas offered (the content-creator persona only while its module is on).
    public static func offered(contentCreator: Bool) -> [WorkPersona] {
        WorkPersona.allCases.filter { $0 != .contentCreator || contentCreator }
    }

    /// The chosen persona: the new setting, else what the older settings said (profession first, then the sidebar focus).
    public static func persona(_ d: UserDefaults = .standard) -> WorkPersona? {
        if let raw = d.string(forKey: personaKey), let p = WorkPersona(rawValue: raw) { return p }
        for key in [professionKey, jobsProfessionKey] {
            if let raw = d.string(forKey: key), let p = WorkPersona(applicationID: ApplicationDefinitionID(rawValue: raw)) { return p }
        }
        return d.string(forKey: focusKey).flatMap(WorkPersona.init(sidebarFocus:))
    }

    /// The chosen subject (a case template id), else the persona's usual one.
    public static func subject(_ d: UserDefaults = .standard) -> String? {
        if let raw = d.string(forKey: subjectKey), CaseTemplate.template(id: raw) != nil { return raw }
        return persona(d)?.defaultSubject
    }

    /// Choose the persona and subject: writes the new settings and the older ones every screen reads.
    public static func choose(persona: WorkPersona, subject: String?, _ d: UserDefaults = .standard) {
        d.set(persona.rawValue, forKey: personaKey)
        if let subject, CaseTemplate.template(id: subject) != nil { d.set(subject, forKey: subjectKey) } else { d.removeObject(forKey: subjectKey) }
        d.set(persona.sidebarFocus, forKey: focusKey)
        d.set(persona.applicationID.rawValue, forKey: professionKey)
        d.set(persona.applicationID.rawValue, forKey: jobsProfessionKey)
    }

    /// The persona a case works under: the one it was opened under, else the person's.
    public static func persona(forCase caseID: UUID, _ d: UserDefaults = .standard) -> WorkPersona? {
        if let map = AppDefaults.store.dictionary(forKey: "kalsmritikosh.matterPersona") as? [String: String], let raw = map[caseID.uuidString],
           let p = WorkPersona(applicationID: ApplicationDefinitionID(rawValue: raw)) { return p }
        return persona(d)
    }
}

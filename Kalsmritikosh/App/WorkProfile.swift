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
        case .investigator: return [.caseReport, .exhibitList, .custodyReport]
        case .siu: return [.caseReport, .siuReferral, .exhibitList, .custodyReport]
        case .lawyer: return [.caseReport, .exhibitList, .privilegeLog, .production]
        case .forensicAccountant: return [.caseReport, .forensicEngagement, .exhibitList]
        case .genealogist: return [.caseReport, .proofArgument, .exhibitList]
        case .compliance: return [.caseReport, .hrReport, .exhibitList, .caseLog]
        case .journalist: return [.caseReport, .claimTable, .factCheckMemo]
        case .researcher: return [.caseReport, .researchReview]
        case .individual: return [.caseReport, .disputeFile]
        case .contentCreator: return [.caseReport, .claimTable]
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

    /// The reference numbers this profession files a case under (asked for in New case, printed in the report).
    public var referenceLabels: [String] {
        switch self {
        case .siu: return ["Claim number", "Policy number", "Date of loss", "Amount claimed"]
        case .lawyer: return ["Court or case number", "Client reference"]
        case .forensicAccountant: return ["Engagement reference", "Period examined"]
        case .individual: return ["Account, policy or tenancy reference", "Their reference"]
        case .compliance: return ["Complaint reference"]
        case .investigator, .journalist, .researcher, .genealogist, .contentCreator: return []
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

    /// Auto-fill also gives each case document an exhibit number — for every persona that hands over an exhibit list.
    public var autoFillNumbersExhibits: Bool { outputs.contains(.exhibitList) }
    /// Auto-fill looks for privilege wording and adds review tasks — legal work only (noise everywhere else).
    public var autoFillChecksPrivilege: Bool { self == .lawyer }

    /// Whether auto-fill imports the bank statements already in a case (persona walk 2026-12-07): work that follows money.
    public var autoFillImportsStatements: Bool {
        switch self {
        case .forensicAccountant, .siu, .investigator, .compliance, .lawyer, .individual: return true
        case .journalist, .researcher, .genealogist, .contentCreator: return false
        }
    }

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
    case caseReport, exhibitList, custodyReport, caseLog, privilegeLog, claimTable
    /// The specialist screens, opened with this case (their next new draft fills from it).
    case siuReferral, hrReport, production, forensicEngagement, proofArgument, factCheckMemo, researchReview, disputeFile
    public func label(for persona: WorkPersona) -> String {
        switch self {
        case .caseReport: return persona.reportName + " (PDF)"
        case .exhibitList: return "Exhibit list"
        case .custodyReport: return "Custody report"
        case .caseLog: return "Case log"
        case .privilegeLog: return "Privilege log"
        case .claimTable: return "Claim table"
        case .siuReferral: return "SIU referral"
        case .hrReport: return "HR investigation report"
        case .production: return "Production set (Bates numbers)"
        case .forensicEngagement: return "Forensic engagement report"
        case .proofArgument: return "Proof argument"
        case .factCheckMemo: return "Fact-check memo"
        case .researchReview: return "Research review"
        case .disputeFile: return "Dispute file"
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

    /// The persona a case works under. CS2 (owner 2026-12-10): the case's own professional context, resolved by case id
    /// from the ledger (CaseContextBook), is the authority — a case recorded before contexts were kept follows its documented
    /// suggestion, else neutral words. Only while the case's context has not been read yet (the moment a window opens) does
    /// the older path answer: the profession remembered for the case, else the person's — compatibility, never authority.
    public static func persona(forCase caseID: UUID, _ d: UserDefaults = .standard) -> WorkPersona? {
        if let resolved = CaseContextBook.shared.resolution(for: caseID) { return resolved.persona }
        if let map = AppDefaults.store.dictionary(forKey: "kalsmritikosh.matterPersona") as? [String: String], let raw = map[caseID.uuidString],
           let p = WorkPersona(applicationID: ApplicationDefinitionID(rawValue: raw)) { return p }
        return persona(d)
    }
}

/// Owner 2026-12-07 ("each persona … a very known environment"): the words a case uses for its persona — what an issue is
/// called and what its outcomes are called, how the report is headed, whether it carries an investigator's declaration
/// and an internal appendix. The records are the same for everyone; only the words change. nil persona = the investigator
/// wording the app always had.
public nonisolated struct PersonaLanguage: Sendable, Equatable {
    /// One issue / several ("allegation" / "allegations", "claim" / "claims"…).
    public let issue: String
    public let issues: String
    /// The outcome labels for pending, substantiated, unsubstantiated, inconclusive, withdrawn.
    public let outcomes: [AllegationDisposition: String]
    /// The person who brought the matter ("Complainant", "Referred by", "Client" …); nil: no intake section in the report.
    public let broughtBy: String?
    /// The report's findings heading.
    public let findingsHeading: String
    /// The closing statement's heading; nil: no declaration (a person's own file needs none).
    public let declarationHeading: String?
    /// The internal working file (preservation, conflict checks, retention, the case log) after the report.
    public let internalAppendix: Bool
    /// The case tabs' names for the plan and people sections.
    public let planTab: String
    public let peopleTab: String

    public func outcome(_ d: AllegationDisposition) -> String { outcomes[d] ?? d.label }
    /// "an allegation", "a claim", "an issue".
    public var anIssue: String { ("aeiou".contains(issue.prefix(1).lowercased()) ? "an " : "a ") + issue }
    public var issuesTitle: String { issues.prefix(1).uppercased() + issues.dropFirst() }

    static func outcomes(_ pending: String, _ yes: String, _ no: String, _ unclear: String, _ withdrawn: String) -> [AllegationDisposition: String] {
        [.pending: pending, .substantiated: yes, .unsubstantiated: no, .inconclusive: unclear, .withdrawn: withdrawn]
    }

    public static let investigation = PersonaLanguage(
        issue: "allegation", issues: "allegations",
        outcomes: outcomes("Pending", "Substantiated", "Unsubstantiated", "Inconclusive", "Withdrawn"),
        broughtBy: "Complainant", findingsHeading: "Allegations and findings", declarationHeading: "Investigator's declaration",
        internalAppendix: true, planTab: "Plan & allegations", peopleTab: "People & interviews")

    public static func `for`(_ persona: WorkPersona?) -> PersonaLanguage {
        switch persona {
        case .lawyer?:
            return PersonaLanguage(issue: "issue", issues: "issues", outcomes: outcomes("Open", "Proven", "Not proven", "Not decided", "Withdrawn"),
                                   broughtBy: "Client", findingsHeading: "Issues and findings", declarationHeading: "Prepared by",
                                   internalAppendix: true, planTab: "Plan & issues", peopleTab: "People & witnesses")
        case .journalist?, .contentCreator?:
            return PersonaLanguage(issue: "claim", issues: "claims", outcomes: outcomes("To check", "Verified", "False", "Unverifiable", "Dropped"),
                                   broughtBy: "Tip from", findingsHeading: "Claims and verdicts", declarationHeading: "Checked by",
                                   internalAppendix: false, planTab: "Plan & claims", peopleTab: "People & sources")
        case .siu?:
            return PersonaLanguage(issue: "red flag", issues: "red flags", outcomes: outcomes("Open", "Confirmed", "Not confirmed", "Inconclusive", "Withdrawn"),
                                   broughtBy: "Referred by", findingsHeading: "Red flags and findings", declarationHeading: "Investigator's declaration",
                                   internalAppendix: true, planTab: "Plan & red flags", peopleTab: "People & statements")
        case .researcher?:
            return PersonaLanguage(issue: "concern", issues: "concerns", outcomes: outcomes("Open", "Supported", "Not supported", "Inconclusive", "Withdrawn"),
                                   broughtBy: "Raised by", findingsHeading: "Concerns and findings", declarationHeading: "Prepared by",
                                   internalAppendix: true, planTab: "Plan & concerns", peopleTab: "People & interviews")
        case .genealogist?:
            return PersonaLanguage(issue: "research question", issues: "research questions",
                                   outcomes: outcomes("Open", "Proven", "Disproven", "Not proven", "Withdrawn"),
                                   broughtBy: "Client", findingsHeading: "Research questions and conclusions", declarationHeading: "Researcher's statement",
                                   internalAppendix: false, planTab: "Plan & questions", peopleTab: "People & relationships")
        case .individual?:
            return PersonaLanguage(issue: "point", issues: "points", outcomes: outcomes("Open", "Shown", "Not shown", "Unclear", "Dropped"),
                                   broughtBy: nil, findingsHeading: "What I say happened, and the proof", declarationHeading: nil,
                                   internalAppendix: false, planTab: "Plan & points", peopleTab: "People & contacts")
        case .forensicAccountant?:
            return PersonaLanguage(issue: "question", issues: "questions", outcomes: outcomes("Open", "Established", "Not established", "Inconclusive", "Withdrawn"),
                                   broughtBy: "Instructed by", findingsHeading: "Questions and findings", declarationHeading: "Prepared by",
                                   internalAppendix: true, planTab: "Plan & questions", peopleTab: "People & counterparties")
        case .investigator?, .compliance?, nil:
            return .investigation
        }
    }
}

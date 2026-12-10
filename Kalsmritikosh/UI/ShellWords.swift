//
//  ShellWords.swift
//  Kalsmritikosh
//
//  Persona walk 2026-12-07 (the window shell): the sidebar, Home, the list of cases and New case in each persona's own
//  words. A lawyer works on matters, a journalist on stories, someone with their own dispute on "my files"; only the
//  professions that take in reports (investigators, SIU, compliance, lawyers, forensic accountants) see intake, triage
//  and legal-hold counts. Read from the test host's own preferences in tests (AppDefaults.store).
//

import Foundation

public nonisolated struct ShellWords: Sendable, Equatable {
    /// The persona's word for one case ("matter", "story", "research case").
    public let caseWord: String
    /// The list's name in the sidebar and its heading ("Matters", "My files").
    public let casesTitle: String
    /// The line under the list's heading.
    public let casesLead: String
    /// Home's first button ("Start a matter").
    public let startLabel: String
    /// Home's second button ("Resume a matter").
    public let resumeLabel: String
    /// The list's New button ("New matter…").
    public let newLabel: String
    /// Whether this work takes in reports: intake, triage and legal holds are part of their day.
    public let takesInReports: Bool

    public static func current(_ d: UserDefaults = AppDefaults.store) -> ShellWords { .for(WorkProfile.persona(d)) }

    // MARK: Inside a case (persona walk follow-up 2026-12-08)
    //
    // The investigator's names stay the defaults: Help, the guide and the generated manual quote them, and GuideView says
    // them in the person's own words (PersonaEveryday.personalised). Someone with their own dispute works on "my file".

    private var isOwnFile: Bool { caseWord == "file" }

    /// The case's search button ("Search matter evidence", "Search the story's sources").
    public var searchCaseLabel: String {
        switch caseWord {
        case "case": return "Search case evidence"
        case "story": return "Search the story's sources"
        case "project": return "Search the project's sources"
        case "research case": return "Search the research case's records"
        case "file": return "Search my file's papers"
        default: return "Search \(caseWord) evidence"
        }
    }

    /// The case's Ask button ("Ask about this matter", "Ask about my file").
    public var askCaseLabel: String {
        caseWord == "case" ? "Ask about this case" : isOwnFile ? "Ask about my file" : "Ask about this \(caseWord)"
    }

    /// The case's Auto-fill button ("Auto-fill this matter", "Auto-fill my file").
    public var autoFillLabel: String {
        caseWord == "case" ? "Auto-fill this case" : isOwnFile ? "Auto-fill my file" : "Auto-fill this \(caseWord)"
    }

    /// The case map's search menu ("Search this case", "Search this matter", "Search my file") — GUI walk 2026-12-08.
    public var searchMenuLabel: String {
        caseWord == "case" ? "Search this case" : isOwnFile ? "Search my file" : "Search this \(caseWord)"
    }

    /// The case map's tools menu ("Case tools", "Matter tools", "My file's tools") — GUI walk 2026-12-08.
    public var toolsMenuLabel: String {
        caseWord == "case" ? "Case tools" : isOwnFile ? "My file's tools" : caseColumn + " tools"
    }

    /// Map story P5 — the case map's "Draw the story" ("Draw the matter's story", "Draw the story's trail", "Draw my file").
    public var drawStoryLabel: String {
        switch caseWord {
        case "case": return "Draw the story"
        case "story": return "Draw the story's trail"
        case "file": return "Draw my file"
        default: return "Draw the \(caseWord)'s story"
        }
    }

    /// The list's first column ("Case", "Matter", "Research case", "My file").
    public var caseColumn: String { isOwnFile ? "My file" : caseWord.prefix(1).uppercased() + caseWord.dropFirst() }

    /// How urgent a case is: "Severity" where reports are rated, "Priority" for everyone else (the same stored value).
    public var severityTitle: String { takesInReports ? "Severity" : "Priority" }

    /// Professional Jobs under the person's own name for it. Someone sorting out their own dispute has no profession;
    /// the screen (and its destination) is the same.
    public var jobsTitle: String { isOwnFile ? "Guided steps" : "Professional Jobs" }

    /// A stage as this persona says it. Intake and triage are the daily words of work that takes in reports; for a
    /// story, a project, a family question or one's own file the same stages are "Just started" and "Deciding".
    public func stageLabel(_ stage: CaseStage) -> String {
        guard !takesInReports else { return stage.label }
        switch stage {
        case .intake: return "Just started"
        case .triage: return "Deciding"
        default: return stage.label
        }
    }

    /// "a matter", "an engagement", "my file" — the case word with its article.
    public var oneCase: String { isOwnFile ? "my file" : String(resumeLabel.dropFirst("Resume ".count)) }

    public static func `for`(_ persona: WorkPersona?) -> ShellWords {
        let word = persona?.caseWord ?? "case"
        let a = word.first.map { "aeiou".contains($0) } == true ? "an" : "a"
        let title: String
        let lead: String
        switch persona {
        case .lawyer?: title = "Matters"; lead = "Every matter you are working on — what needs you next is at the top."
        case .journalist?: title = "Stories"; lead = "Every story you are checking — what needs you next is at the top."
        case .researcher?, .contentCreator?: title = "Projects"; lead = "Every project you are researching — what needs you next is at the top."
        case .siu?: title = "Claims"; lead = "Every claim under review, from referral to decision — what needs you next is at the top."
        case .forensicAccountant?: title = "Engagements"; lead = "Every engagement — what needs you next is at the top."
        case .genealogist?: title = "Research cases"; lead = "Every family question you are proving — what needs you next is at the top."
        case .individual?: title = "My files"; lead = "Each thing you are sorting out, with its papers — what needs you next is at the top."
        case .compliance?: title = "Cases"; lead = "Every complaint and concern from intake to closure — what needs you next is at the top."
        case .investigator?, nil: title = "Cases"; lead = "Every investigation from intake to closure — what needs you next is at the top."
        }
        let start = persona == .investigator || persona == nil ? "Start an investigation" : "Start \(a) \(word)"
        let takes: Bool
        switch persona {
        case .investigator?, .siu?, .compliance?, .lawyer?, .forensicAccountant?, nil: takes = true
        default: takes = false
        }
        return ShellWords(caseWord: word, casesTitle: title, casesLead: lead, startLabel: start,
                          resumeLabel: "Resume \(a) \(word)", newLabel: "New \(word)…", takesInReports: takes)
    }
}

extension Destination {
    /// Everything else's names in everyday words where the screen's own name is the engine's (persona walk follow-up
    /// 2026-12-08). The ⌘K palette finds a screen by either name; the destination and its own title are unchanged.
    nonisolated static let plainNames: [Destination: String] = [
        .workCenter: "Guided workflows", .dataLab: "Result tables", .matrix: "One question to every document",
        .compareDocs: "Compare documents", .explore: "Map of who connects to whom", .fundFlow: "Where the money went",
        .emailThreads: "Email conversations", .story: "The whole story of a subject", .history: "What happened, told in order",
        .reasoning: "Root-cause analysis", .hypotheses: "Weigh explanations", .privilegeStudio: "Privilege log",
        .jnStudio: "Fact-check", .sopBoard: "Procedures followed", .insights: "Gaps and patterns",
        .knowledge: "People, places and events", .assertions: "Statements found in the documents",
        .audit: "Custody and decision record", .verifyReceipt: "Check an export receipt", .freshness: "Facts to check again",
        .trends: "Patterns over time", .query: "Precise search", .sutra: "Rules each job follows",
        .dossier: "Everything about a person", .convert: "Convert files", .authenticity: "Is a file genuine?",
        .redaction: "Redact a PDF",
    ]

    /// The screen's name as this persona sees it where the sidebar and lists show it ("Matters" for Cases, "Guided steps"
    /// for Professional Jobs when sorting out one's own dispute). The destination and its palette entry keep `title`.
    func personaTitle(_ words: ShellWords) -> String {
        switch self {
        case .cases: return words.casesTitle
        case .work: return words.jobsTitle
        default: return self.title
        }
    }
}

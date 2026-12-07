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

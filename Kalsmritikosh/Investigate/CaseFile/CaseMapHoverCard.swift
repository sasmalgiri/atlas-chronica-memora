//
//  CaseMapHoverCard.swift
//  Kalsmritikosh
//
//  Map story P3 (docs/MAP_STORY_DESIGN_2026-12-09.md §3.5): what the card beside the pointer says about an item or a line,
//  PURE, as plain lines. The same lines are the keyboard's Quick look (Space) and VoiceOver's custom content, so nothing is
//  only on hover. Every card names: the kind in plain words, a summary, the sources with the document name and page, the
//  recorded state and review state, and who recorded it and when. A rule line says it is a hint read from the records; an
//  AI line says it is not a decision. No emoji is ever in these words.
//

import Foundation

public nonisolated struct CaseMapHoverCard: Sendable, Equatable {
    public struct Line: Sendable, Equatable, Hashable {
        /// What the line is about ("Kind", "Sources", "State") — the VoiceOver custom content's label.
        public let title: String
        public let text: String
    }
    /// The SF Symbol shown beside the heading (never spoken).
    public let symbol: String
    /// "Person: Vikram Rao" / "Bank statement —approved→ Payment".
    public let heading: String
    public let lines: [Line]
    /// One line on how to act on it ("Click to open").
    public let hint: String

    /// Everything as one text (the Quick look's copy, and the tests).
    public var text: String { ([heading] + lines.map { "\($0.title): \($0.text)" } + [hint]).joined(separator: "\n") }
    public func line(_ title: String) -> String? { lines.first { $0.title == title }?.text }
}

public extension CaseMapHoverCard {
    /// The most sources listed by name (then "+n more").
    static let sourcesShown = 2

    /// "this matter", "my file", "this story" — the case in the profession's word.
    /// CS3: a complete phrase of the concept (`noun.<concept>.this`), in the interface language.
    static func thisCase(_ caseWord: String) -> String { CaseNoun.from(conceptWord: caseWord).this() }
    /// A text with "this case" in the profession's word. The text it rewrites is the map's English record text, so the
    /// replacement is the English phrase too (a translated text carries its own words).
    static func worded(_ s: String, caseWord: String) -> String {
        let noun = CaseNoun.from(conceptWord: caseWord)
        return noun == .case ? s : s.replacingOccurrences(of: "this case", with: noun.this(L10n.englishBundle))
    }

    /// One source in words: "statement.pdf, p. 4 — “the words…”" (the page only where the passage records one).
    static func sourceLine(_ s: CaseMapSourceRef, places: [UUID: String]) -> String {
        let name = s.documentName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        var out = name.isEmpty ? "A document of this case" : name
        if let b = s.blockID, let place = places[b], place != CaseCitationText.pageNotRecorded { out += ", \(place)" }
        else if s.blockID != nil { out += ", \(CaseCitationText.pageNotRecorded)" }
        if let q = s.quote?.trimmingCharacters(in: .whitespacesAndNewlines), !q.isEmpty {
            out += " — “\(q.count > 120 ? String(q.prefix(119)) + "…" : q)”"
        }
        return out
    }

    static func sourcesText(_ sources: [CaseMapSourceRef], places: [UUID: String]) -> String {
        guard !sources.isEmpty else { return "None recorded" }
        var parts = sources.prefix(sourcesShown).map { sourceLine($0, places: places) }
        if sources.count > sourcesShown { parts.append("+\(sources.count - sourcesShown) more") }
        return "\(sources.count) — " + parts.joined(separator: "; ")
    }

    static func whenText(_ d: Date?) -> String? { d.map { ExportDateStyle.day($0) } }

    /// The card for an item.
    static func node(_ n: CaseMapNode, in p: CaseMapProjection, places: [UUID: String] = [:], caseWord: String = "case",
                     kindLabel: String? = nil) -> CaseMapHoverCard {
        let found = CaseMapStoryRules.isFoundName(n.id)
        let kind = found ? "Name found in the documents" : (kindLabel ?? n.kind.label)
        var lines: [Line] = [Line(title: String(localized: "map.card.kind", defaultValue: "Kind", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: kind)]
        if let w = n.wording?.trimmingCharacters(in: .whitespacesAndNewlines), !w.isEmpty, w != n.title {
            lines.append(Line(title: String(localized: "map.card.summary", defaultValue: "Summary", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: w.count > 240 ? String(w.prefix(239)) + "…" : w))
        }
        lines.append(Line(title: String(localized: "map.card.state", defaultValue: "State", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: worded("\(n.status.kind.label) — \(n.status.text)", caseWord: caseWord)))
        lines.append(Line(title: String(localized: "map.card.review", defaultValue: "Review", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: n.review.label))
        if let d = n.dateLabel { lines.append(Line(title: String(localized: "map.card.date", defaultValue: "Date", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: d)) }
        if let m = n.money { lines.append(Line(title: String(localized: "map.card.amount", defaultValue: "Amount", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: m.display)) }
        lines.append(Line(title: String(localized: "map.card.sources", defaultValue: "Sources", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: sourcesText(n.sources, places: places)))
        let who = n.author?.label ?? "Not recorded"
        lines.append(Line(title: String(localized: "map.card.recorded", defaultValue: "Recorded", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: who + (whenText(n.recordedAt).map { " on \($0)" } ?? "")))
        var badges: [String] = []
        if n.status.kind == .unassessed || n.status.kind == .unsupported { badges.append("source not checked") }
        if n.review.awaitingReview { badges.append("needs review") }
        if n.changedSourceWarning != nil || n.status.kind == .stale { badges.append("changed since") }
        if n.status.kind == .restricted { badges.append("restricted") }
        if p.links(of: n.id).contains(where: { $0.type == .challenges || ($0.type == .derivedFrom && $0.from.kind == .contradiction) }) || n.kind == .contradiction {
            badges.append("in a contradiction")
        }
        if !badges.isEmpty { lines.append(Line(title: String(localized: "map.card.marks", defaultValue: "Marks", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: badges.joined(separator: " · "))) }
        let counts = Dictionary(grouping: p.links(of: n.id), by: { $0.type.family })
        if !counts.isEmpty {
            let order: [CaseMapLinkType.Family] = [.evidence, .financial, .people, .work, .event, .identity, .arrangement]
            let text = order.compactMap { f in counts[f].map { "\($0.count) \(familyWord(f))" } }.joined(separator: " · ")
            lines.append(Line(title: String(localized: "map.card.lines", defaultValue: "Lines", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: text))
        }
        let hint = found ? "Select it to add it to \(thisCase(caseWord)) as a person with one click. It is never added on its own."
                         : "Click to open it in the details · Space shows this card for the selected item"
        return CaseMapHoverCard(symbol: n.kind.symbol, heading: "\(kind): \(n.title)", lines: lines, hint: hint)
    }

    static func familyWord(_ f: CaseMapLinkType.Family) -> String {
        switch f {
        case .evidence: return "evidence"
        case .identity: return "identity"
        case .event: return "events"
        case .work: return "work"
        case .financial: return "money"
        case .arrangement: return "structure"
        case .people: return "people"
        }
    }

    /// The card for a line.
    static func link(_ l: CaseMapLink, in p: CaseMapProjection, places: [UUID: String] = [:], caseWord: String = "case") -> CaseMapHoverCard {
        let a = p.node(l.from)?.title ?? "an item", b = p.node(l.to)?.title ?? "an item"
        let verb = CaseMapStyle.label(l, in: p)
        let heading = l.directed ? "\(a) —\(verb)→ \(b)" : "\(a) — \(verb) — \(b)"
        var lines: [Line] = [Line(title: String(localized: "map.card.kind", defaultValue: "Kind", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: worded(l.type.label, caseWord: caseWord))]
        lines.append(Line(title: String(localized: "map.card.why", defaultValue: "Why", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: worded(l.basis, caseWord: caseWord)))
        lines.append(Line(title: String(localized: "map.card.sources", defaultValue: "Sources", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: sourcesText(l.sources, places: places)))
        lines.append(Line(title: String(localized: "map.card.comesfrom", defaultValue: "Comes from", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: "\(l.origins.count) record(s) — " + Array(Set(l.origins.map { originWord($0.kind) })).sorted().joined(separator: ", ")))
        lines.append(Line(title: String(localized: "map.card.asserted", defaultValue: "Asserted", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: worded(l.assertedBy.label, caseWord: caseWord)))
        lines.append(Line(title: String(localized: "map.card.state", defaultValue: "State", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: worded("\(l.status.kind.label) — \(l.status.text)", caseWord: caseWord)))
        lines.append(Line(title: String(localized: "map.card.review", defaultValue: "Review", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: l.review.label))
        lines.append(Line(title: String(localized: "map.card.certainty", defaultValue: "Certainty", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: l.certainty.label))
        if let v = l.validity { lines.append(Line(title: String(localized: "map.card.whenitholds", defaultValue: "When it holds", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: v.label)) }
        if let d = whenText(l.recordedAt) { lines.append(Line(title: String(localized: "map.card.recorded", defaultValue: "Recorded", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: d)) }
        // Map story P5 — a suggestion waits for a person's decision.
        if CaseMapStyle.isSuggestion(l) {
            lines.append(Line(title: String(localized: "map.card.decide", defaultValue: "Decide", table: "Shell", bundle: L10n.bundle, comment: "Hover card of the case map: the name of one line."), text: "Accept, Correct, Reject or Later" + (l.suggestion?.cited == false ? " — no passage was verified for it" : "")))
        }
        let hint: String
        switch l.assertedBy {
        case .rule: hint = "A hint read from the records — change the record it comes from to change it"
        case .model: hint = "Suggested by the AI — not a decision"
        case .investigator: hint = "Click to open the line in the details"
        }
        return CaseMapHoverCard(symbol: "line.diagonal.arrow", heading: heading, lines: lines, hint: hint)
    }

    /// A record kind in words (what a line comes from).
    static func originWord(_ k: CaseMapRecordKind) -> String {
        switch k {
        case .caseFile: return "the case file"
        case .allegation: return "a question"
        case .hypothesis: return "a hypothesis"
        case .task: return "a task"
        case .approval: return "an approval"
        case .personAttribute: return "a profile line"
        case .ledgerEvent: return "an event read from a document"
        case .entityMention: return "a name in a document"
        case .ledgerRelationship: return "a relationship stated in a document"
        case .emailMessage: return "an email message"
        case .investigatorLink: return "your own link"
        case .rule: return "a rule"
        case .aiProposal: return "an AI suggestion"
        case .moneyTransaction, .moneyRecord: return "a money record"
        case .moneyAccount, .accountRelation: return "an account record"
        case .allegationEvidence: return "an evidence-grid row"
        case .hypothesisEvidence: return "a hypothesis citation"
        case .journal: return "a chronology entry"
        case .contradiction: return "a contradiction"
        case .interview: return "an interview"
        case .addendum: return "a statement correction"
        case .request: return "an evidence request"
        case .requestReceipt: return "a receipt for a request"
        case .exhibit: return "an exhibit"
        case .document: return "a document"
        case .report, .reportPoint, .reportItem, .qualification: return "a report record"
        case .workLink, .actionContract, .actionDependency: return "a work record"
        case .frameMember: return "a placement"
        case .identityDecision, .reviewDecision: return "a recorded decision"
        case .person, .ledgerEntity: return "a person record"
        }
    }
}

//
//  NavigationMap.swift
//  Kalsmritikosh
//
//  Navigation merge (Core and Add-On Scope 2026-11-06, §3 and §9.5–9.6). Four global areas — Cases,
//  Evidence, Search and Outputs — with Settings and Help as utilities and every specialist screen under
//  More tools and the ⌘K palette. Nothing was removed: every `Destination` keeps its raw value (so saved
//  Back/Forward history, palette and menu entries and `SurfaceOpener` calls still resolve) and maps here
//  to the area it now lives in and the surface that shows it. The rules are pure, so the mapping is
//  tested without a window (NavigationMergeTests).
//

import Foundation

/// The area of the app a screen belongs to: the sidebar row that is highlighted while it is open.
public nonisolated enum NavHome: String, CaseIterable, Sendable {
    case cases, evidence, search, outputs, moreTools, settings, help

    public var title: String {
        switch self {
        case .cases: return String(localized: "area.cases", defaultValue: "Cases", table: "Shell", bundle: L10n.bundle, comment: "Name of one of the app's areas (sidebar).")
        case .evidence: return String(localized: "area.evidence", defaultValue: "Evidence", table: "Shell", bundle: L10n.bundle, comment: "Name of one of the app's areas (sidebar).")
        case .search: return String(localized: "area.search", defaultValue: "Search", table: "Shell", bundle: L10n.bundle, comment: "Name of one of the app's areas (sidebar).")
        case .outputs: return String(localized: "area.outputs", defaultValue: "Outputs", table: "Shell", bundle: L10n.bundle, comment: "Name of one of the app's areas (sidebar).")
        case .moreTools: return String(localized: "area.moreTools", defaultValue: "Everything else", table: "Shell", bundle: L10n.bundle, comment: "Name of one of the app's areas (sidebar).")
        case .settings: return String(localized: "area.settings", defaultValue: "Settings", table: "Shell", bundle: L10n.bundle, comment: "Name of one of the app's areas (sidebar).")
        case .help: return String(localized: "area.help", defaultValue: "Help", table: "Shell", bundle: L10n.bundle, comment: "Name of one of the app's areas (sidebar).")
        }
    }

    /// The four global areas, in sidebar and ⌘1–⌘4 order.
    public static let primaries: [NavHome] = [.cases, .evidence, .search, .outputs]
}

/// The sections of the Evidence area. Each is an existing screen; the old destinations open their section.
/// Persona walk 2026-12-07: the titles are everyday words — the topics list is "Subjects", the per-file reading report is
/// "Reading quality", and "Reading progress" replaces the engine dashboard as a tab (the dashboard opens from its
/// "Technical details…" button). The raw values are unchanged, so saved navigation still resolves.
public nonisolated enum EvidenceSection: String, CaseIterable, Identifiable, Sendable {
    case sources, library, completeness, live
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .sources: return String(localized: "evidence.section.sources", defaultValue: "Sources", table: "Shell", bundle: L10n.bundle, comment: "Tab of the Evidence area.")
        case .library: return String(localized: "evidence.section.library", defaultValue: "Subjects", table: "Shell", bundle: L10n.bundle, comment: "Tab of the Evidence area.")
        case .completeness: return String(localized: "evidence.section.completeness", defaultValue: "Reading quality", table: "Shell", bundle: L10n.bundle, comment: "Tab of the Evidence area.")
        case .live: return String(localized: "evidence.section.live", defaultValue: "Reading progress", table: "Shell", bundle: L10n.bundle, comment: "Tab of the Evidence area.")
        }
    }
}

/// The sections of the Outputs area: saved answers, saved questions, notes and work products.
public nonisolated enum OutputsSection: String, CaseIterable, Identifiable, Sendable {
    case answers, saved, notebook, handoff
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .answers: return String(localized: "outputs.section.answers", defaultValue: "Saved answers", table: "Shell", bundle: L10n.bundle, comment: "Tab of the Outputs area.")
        case .saved: return String(localized: "outputs.section.saved", defaultValue: "Saved questions", table: "Shell", bundle: L10n.bundle, comment: "Tab of the Outputs area.")
        case .notebook: return String(localized: "outputs.section.notebook", defaultValue: "Notebook", table: "Shell", bundle: L10n.bundle, comment: "Tab of the Outputs area.")
        case .handoff: return String(localized: "outputs.section.handoff", defaultValue: "Work products", table: "Shell", bundle: L10n.bundle, comment: "Tab of the Outputs area.")
        }
    }
}

/// What the Search area does: find words, or ask a question (Ask lives here, not as a homepage).
public nonisolated enum SearchMode: String, CaseIterable, Identifiable, Sendable {
    case find, ask
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .find: return String(localized: "search.mode.find", defaultValue: "Find words", table: "Shell", bundle: L10n.bundle, comment: "Mode of the Search area.")
        case .ask: return String(localized: "search.mode.ask", defaultValue: "Ask a question", table: "Shell", bundle: L10n.bundle, comment: "Mode of the Search area.")
        }
    }
}

/// Where a search or a question looks. The active case is the default; the whole library is chosen.
public nonisolated enum SearchScope: Equatable, Sendable {
    case activeCase(UUID)
    case library

    /// The scope Search opens with: the active case when there is one, else the library.
    public static func initial(activeCase: UUID?) -> SearchScope {
        activeCase.map { .activeCase($0) } ?? .library
    }

    public var caseID: UUID? {
        if case .activeCase(let id) = self { return id }
        return nil
    }
}

/// What the detail area shows for a destination. Every destination has one (no blank screen).
public nonisolated enum NavigationSurface: Equatable, Sendable {
    /// The Evidence area, on a section (nil: the section last used).
    case evidence(EvidenceSection?)
    /// The Outputs area, on a section (nil: the section last used).
    case outputs(OutputsSection?)
    /// The Search area in a mode.
    case search(SearchMode)
    /// The More tools list.
    case moreTools
    /// One screen that holds several former screens as its parts (Track B), on this destination's part.
    case merged(MergedScreen)
    /// The destination's own screen.
    case screen
}

/// Track B (owner 2026-12-05: "switch off, combine, simplify"; merged 2026-12-09). Screens that showed the same idea in
/// several places are one screen each, with the former screens as its parts (a picker at the top). Every former screen
/// keeps its `Destination` raw value — saved Back/Forward history, recent screens, ⌘K entries ("go.history") and
/// `SurfaceOpener` calls still resolve — and opens the merged screen on its own part. Nothing is removed. Screens that
/// only look alike but do different jobs were kept apart; the reasons are in docs/MAKE_IT_EASY_PLAN.md (Track B).
public nonisolated enum MergedScreen: String, CaseIterable, Identifiable, Sendable {
    /// B4 — one timeline: dated events, what happened told in order, and a subject's whole story.
    case timeline
    /// B9 — people: one person's file, the map of who connects to whom, and the chain between two.
    case people
    /// B12 — one "Needs attention" list: what to resolve, gaps and patterns, what changed, facts by status, statements.
    case attention
    /// B3 — the work of a profession: its jobs, guided workflows, and the interview and records logs.
    case work

    public var id: String { rawValue }

    /// The parts, in the picker's order; the first is the destination the merged screen is listed under.
    public var parts: [Destination] {
        switch self {
        case .timeline: return [.timeline, .history, .story]
        case .people: return [.dossier, .explore, .connections]
        case .attention: return [.review, .insights, .changes, .findings, .assertions]
        case .work: return [.work, .workCenter, .registers]
        }
    }

    /// The destination the lists show for the merged screen.
    public var host: Destination { parts[0] }

    /// The merged screen's name.
    public var title: String {
        switch self {
        case .timeline: return String(localized: "merged.timeline", defaultValue: "Timeline", table: "Shell", bundle: L10n.bundle, comment: "Name of a screen that combines several parts.")
        case .people: return String(localized: "merged.people", defaultValue: "People", table: "Shell", bundle: L10n.bundle, comment: "Name of a screen that combines several parts.")
        case .attention: return String(localized: "merged.attention", defaultValue: "Needs attention", table: "Shell", bundle: L10n.bundle, comment: "Name of a screen that combines several parts.")
        case .work: return String(localized: "merged.work", defaultValue: "Professional Jobs", table: "Shell", bundle: L10n.bundle, comment: "Name of a screen that combines several parts.")
        }
    }

    /// What the merged screen is for (the More tools row, the palette subtitle of its host and its Help topic).
    public var blurb: String {
        switch self {
        case .timeline: return String(localized: "merged.blurb.timeline", defaultValue: "Every dated event in order, what happened told as a story, and the whole cited story of one subject — one screen, three parts", table: "Shell", bundle: L10n.bundle, comment: "What a combined screen is for (Everything else, palette).")
        case .people: return String(localized: "merged.blurb.people", defaultValue: "One person or company and what each document says about them, the map of who connects to whom, and the chain linking two names", table: "Shell", bundle: L10n.bundle, comment: "What a combined screen is for (Everything else, palette).")
        case .attention: return String(localized: "merged.blurb.attention", defaultValue: "What to resolve, gaps and patterns, what changed since you last looked, facts by status and the statements found — one list of what needs you", table: "Shell", bundle: L10n.bundle, comment: "What a combined screen is for (Everything else, palette).")
        case .work: return String(localized: "merged.blurb.work", defaultValue: "Your profession's jobs, guided workflows step by step, and the interview, records-request and research logs", table: "Shell", bundle: L10n.bundle, comment: "What a combined screen is for (Everything else, palette).")
        }
    }

    /// The name of a part on the picker.
    public static func partTitle(_ d: Destination) -> String {
        switch d {
        case .timeline: return String(localized: "merged.part.timeline", defaultValue: "Dated events", table: "Shell", bundle: L10n.bundle, comment: "Name of one part on a combined screen's picker.")
        case .history: return String(localized: "merged.part.history", defaultValue: "What happened", table: "Shell", bundle: L10n.bundle, comment: "Name of one part on a combined screen's picker.")
        case .story: return String(localized: "merged.part.story", defaultValue: "A subject's story", table: "Shell", bundle: L10n.bundle, comment: "Name of one part on a combined screen's picker.")
        case .dossier: return String(localized: "merged.part.dossier", defaultValue: "One person", table: "Shell", bundle: L10n.bundle, comment: "Name of one part on a combined screen's picker.")
        case .explore: return String(localized: "merged.part.explore", defaultValue: "Who connects", table: "Shell", bundle: L10n.bundle, comment: "Name of one part on a combined screen's picker.")
        case .connections: return String(localized: "merged.part.connections", defaultValue: "Chain between two", table: "Shell", bundle: L10n.bundle, comment: "Name of one part on a combined screen's picker.")
        case .review: return String(localized: "merged.part.review", defaultValue: "To resolve", table: "Shell", bundle: L10n.bundle, comment: "Name of one part on a combined screen's picker.")
        case .insights: return String(localized: "merged.part.insights", defaultValue: "Gaps and patterns", table: "Shell", bundle: L10n.bundle, comment: "Name of one part on a combined screen's picker.")
        case .changes: return String(localized: "merged.part.changes", defaultValue: "What changed", table: "Shell", bundle: L10n.bundle, comment: "Name of one part on a combined screen's picker.")
        case .findings: return String(localized: "merged.part.findings", defaultValue: "Facts by status", table: "Shell", bundle: L10n.bundle, comment: "Name of one part on a combined screen's picker.")
        case .assertions: return String(localized: "merged.part.assertions", defaultValue: "Statements found", table: "Shell", bundle: L10n.bundle, comment: "Name of one part on a combined screen's picker.")
        case .work: return String(localized: "merged.part.work", defaultValue: "Jobs", table: "Shell", bundle: L10n.bundle, comment: "Name of one part on a combined screen's picker.")
        case .workCenter: return String(localized: "merged.part.workCenter", defaultValue: "Guided workflows", table: "Shell", bundle: L10n.bundle, comment: "Name of one part on a combined screen's picker.")
        case .registers: return String(localized: "merged.part.registers", defaultValue: "Logs", table: "Shell", bundle: L10n.bundle, comment: "Name of one part on a combined screen's picker.")
        default: return d.rawValue   // not a part of any merged screen (never shown)
        }
    }

    /// The merged screen a destination is part of (nil: a screen of its own, or an area's section).
    public static func of(_ d: Destination) -> MergedScreen? { allCases.first { $0.parts.contains(d) } }
}

extension Destination {

    /// The four global areas' own destinations (⌘1–⌘4), then the utilities under them.
    nonisolated static let primaries: [Destination] = [.cases, .evidence, .search, .outputs]
    nonisolated static let utilities: [Destination] = [.moreTools, .settings, .guide]

    /// The area each screen now lives in. Exhaustive, so a new destination cannot be left without one.
    nonisolated var home: NavHome {
        switch self {
        case .home, .cases, .workspaces, .caseload:
            return .cases
        case .evidence, .sources, .library, .completeness, .live:
            return .evidence
        case .search, .ask:
            return .search
        case .outputs, .answers, .saved, .notebook, .handoff:
            return .outputs
        case .settings:
            return .settings
        case .guide:
            return .help
        case .moreTools, .work, .workCenter, .registers, .dataLab,
             .timeline, .history, .findings, .dossier, .explore, .matrix, .compareDocs, .connections, .story,
             .reasoning, .hypotheses, .hrStudio, .privilegeStudio, .siuStudio, .faStudio, .jnStudio,
             .rsStudio, .gnStudio, .ccStudio, .inStudio, .dsStudio, .sopBoard, .fundFlow, .emailThreads,
             .review, .transcripts, .insights, .changes, .knowledge, .assertions, .audit, .verifyReceipt,
             .authenticity, .citations, .freshness, .trends, .query, .convert, .redaction, .sutra:
            return .moreTools
        }
    }

    /// What the detail area shows for this destination.
    nonisolated var surface: NavigationSurface {
        switch self {
        case .evidence: return .evidence(nil)
        case .sources: return .evidence(.sources)
        case .library: return .evidence(.library)
        case .completeness: return .evidence(.completeness)
        case .live: return .evidence(.live)
        case .outputs: return .outputs(nil)
        case .answers: return .outputs(.answers)
        case .saved: return .outputs(.saved)
        case .notebook: return .outputs(.notebook)
        case .handoff: return .outputs(.handoff)
        case .search: return .search(.find)
        case .ask: return .search(.ask)
        case .moreTools: return .moreTools
        default: return MergedScreen.of(self).map { NavigationSurface.merged($0) } ?? .screen
        }
    }

    /// The optional pack a screen belongs to, when it has one. With the pack off the screen still opens —
    /// work made with it stays readable — and says that the pack is off and where to turn it on.
    nonisolated var requiredPack: ProductModule? {
        switch self {
        case .ccStudio: return .contentCreatorPersona
        default: return nil
        }
    }

    /// The breadcrumb shown for a screen opened from its area ("Evidence ▸ Subjects", "More tools ▸ Timeline").
    var breadcrumb: String {
        switch surface {
        case .evidence(let s?): return "Evidence ▸ \(s.title)"
        case .outputs(let s?): return "Outputs ▸ \(s.title)"
        case .search(let m): return "Search ▸ \(m.title)"
        case .merged(let m): return "Everything else ▸ \(m.title) ▸ \(MergedScreen.partTitle(self))"
        default:
            return home == .moreTools && self != .moreTools ? "Everything else ▸ \(title)" : home.title
        }
    }
}

extension EvidenceSection {
    nonisolated var destination: Destination {
        switch self {
        case .sources: return .sources
        case .library: return .library
        case .completeness: return .completeness
        case .live: return .live
        }
    }
}

extension OutputsSection {
    nonisolated var destination: Destination {
        switch self {
        case .answers: return .answers
        case .saved: return .saved
        case .notebook: return .notebook
        case .handoff: return .handoff
        }
    }
}

/// Compatibility routing: a stored screen name (Back/Forward history, a recent-screens list, a menu or
/// palette entry id "go.<name>", a tutorial step) resolves to a destination and the area it opens in.
public nonisolated enum NavigationCompat {
    /// Every destination raw value the app shipped before the merge (2026-11-07). Each still resolves.
    public static let legacyRawValues: [String] = [
        "home", "ask", "search", "work", "workCenter", "registers", "workspaces", "dataLab",
        "timeline", "history", "findings", "notebook", "dossier", "explore", "matrix", "compareDocs", "connections", "story",
        "reasoning", "hypotheses", "hrStudio", "privilegeStudio", "siuStudio", "faStudio", "jnStudio",
        "rsStudio", "gnStudio", "ccStudio", "inStudio", "dsStudio", "sopBoard", "fundFlow", "emailThreads",
        "review", "handoff", "transcripts", "insights", "changes",
        "knowledge", "assertions", "answers", "audit", "verifyReceipt", "library", "saved",
        "authenticity", "citations", "freshness", "trends", "query",
        "sources", "convert", "completeness", "live", "redaction", "caseload", "cases",
        "guide", "settings", "sutra"
    ]

    /// A stored screen name → its destination (nil for a name this version does not know; the caller
    /// stays where it is rather than opening an empty screen).
    public static func destination(raw: String) -> Destination? {
        let name = raw.hasPrefix("go.") ? String(raw.dropFirst(3)) : raw
        return Destination(rawValue: name)
    }

    /// The fixed shortcuts under the persona header before the merge were Professional Jobs, Cases,
    /// Review and Guide; Cases and Help are now permanent rows, so the two that are not stay as shortcuts.
    public static func personaShortcuts(permanent: Set<Destination>) -> [Destination] {
        [Destination.work, .cases, .review, .guide].filter { !permanent.contains($0) }
    }
}

/// The case the person is working in: the case open in Cases (or open when the app last quit). The
/// preference holds the case id only — never its title or contents (scope §9.8).
public nonisolated enum ActiveCaseContext {
    /// The same key CasesView writes (`CasesView.lastOpenKey`; the tests pin that they agree).
    public static let key = "kalsmritikosh.cases.lastOpen"

    public static func caseID(defaults: UserDefaults = AppDefaults.store) -> UUID? {
        defaults.string(forKey: key).flatMap(UUID.init(uuidString:))
    }

    public static func caseID(raw: String) -> UUID? { UUID(uuidString: raw) }

    /// Open a case on one of its sections: remember the section for that case and make it the active case;
    /// the Cases screen then opens it there.
    public static func prepareOpen(caseID: UUID, tab: String?, defaults: UserDefaults = AppDefaults.store) {
        if let tab {
            var state = CaseWorkspaceStore.load(caseID: caseID, defaults: defaults)
            state.tab = tab
            CaseWorkspaceStore.save(state, caseID: caseID, defaults: defaults)
        }
        defaults.set(caseID.uuidString, forKey: key)
    }
}

/// The words that say whether a screen is working in a case or in the whole library (Evidence, Search,
/// Outputs). Pure, so the label is tested; the screens show exactly these strings.
public nonisolated enum ContextLabel {
    public struct CaseFacts: Equatable, Sendable {
        public let title: String
        public let inScope: Int
        public let excluded: Int
        public let closed: Bool
        public init(title: String, inScope: Int, excluded: Int, closed: Bool = false) {
            self.title = title; self.inScope = inScope; self.excluded = excluded; self.closed = closed
        }
    }

    public static let libraryHeadline = "Whole library — no case is open"
    public static let libraryDetail = "These lists cover every document you added. Open a case in Cases to work within it."

    public static func caseHeadline(_ c: CaseFacts) -> String {
        c.closed ? String(localized: "Active case: \(c.title) (closed)", bundle: L10n.bundle)
                 : String(localized: "Active case: \(c.title)", bundle: L10n.bundle)
    }

    /// The Evidence area in a case: the lists are still the whole library, and the case's own documents
    /// are counted, with excluded ones kept excluded.
    public static func evidenceDetail(_ c: CaseFacts) -> String {
        if c.excluded > 0 {
            return String(localized: "\(c.inScope) documents in this case; \(c.excluded) excluded, and they stay excluded. The lists below cover the whole library; the case's own evidence is in the case file.", bundle: L10n.bundle)
        }
        return String(localized: "\(c.inScope) documents in this case. The lists below cover the whole library; the case's own evidence is in the case file.", bundle: L10n.bundle)
    }

    public static func searchDetail(_ scope: SearchScope, mode: SearchMode, caseTitle: String?) -> String {
        switch (scope, mode) {
        case (.activeCase, .find):
            if let t = caseTitle { return String(localized: "Searching only the documents in “\(t)”. Choose “Whole library” to search everything.", bundle: L10n.bundle) }
            return String(localized: "Searching only the documents in this case. Choose “Whole library” to search everything.", bundle: L10n.bundle)
        case (.activeCase, .ask):
            if let t = caseTitle { return String(localized: "Answers come only from the documents in “\(t)”. Choose “Whole library” to ask across everything.", bundle: L10n.bundle) }
            return String(localized: "Answers come only from the documents in this case. Choose “Whole library” to ask across everything.", bundle: L10n.bundle)
        case (.library, .find):
            return String(localized: "Searching every document in the library, not only one case.", bundle: L10n.bundle)
        case (.library, .ask):
            return String(localized: "Answers may come from any document in the library, not only one case.", bundle: L10n.bundle)
        }
    }
}

extension Destination {
    /// The Evidence section this destination opens (nil for the area itself: the section last used).
    nonisolated var evidenceSection: EvidenceSection? {
        if case .evidence(let s) = surface { return s }
        return nil
    }

    /// The Outputs section this destination opens (nil for the area itself: the section last used).
    nonisolated var outputsSection: OutputsSection? {
        if case .outputs(let s) = surface { return s }
        return nil
    }
}

/// The Search area's scope: the active case by default, the whole library only when the person chooses
/// it. A change of active case starts again from that case; widening is never automatic.
public nonisolated struct SearchAreaState: Equatable, Sendable {
    public private(set) var activeCase: UUID?
    public private(set) var scope: SearchScope

    public init(activeCase: UUID?) {
        self.activeCase = activeCase
        self.scope = .initial(activeCase: activeCase)
    }

    /// The active case changed (opened, closed in Cases, or no longer in the ledger).
    public mutating func caseChanged(_ id: UUID?) {
        guard id != activeCase else { return }
        activeCase = id
        scope = .initial(activeCase: id)
    }

    /// The person chose "Whole library".
    public mutating func widen() { scope = .library }

    /// The person chose "This case" (only when a case is open).
    public mutating func narrow() {
        if let activeCase { scope = .activeCase(activeCase) }
    }

    /// The case a question is asked in (nil: the whole library).
    public func askCase(mode: SearchMode) -> UUID? { mode == .ask ? scope.caseID : nil }
}

/// A screen whose optional pack is off says so, and where to turn it on — never a blank screen.
public nonisolated enum PackNotice {
    public static let remedy = "Turn on in Settings ▸ Modules"

    /// The explanation for a destination whose pack is off (nil: no pack, or the pack is on).
    public static func text(for dest: Destination, isEnabled: (ProductModule) -> Bool = ProductModuleFlags.isEnabled) -> String? {
        guard let pack = dest.requiredPack, !isEnabled(pack) else { return nil }
        return "“\(pack.title)” is switched off. Work made with it earlier stays readable here; making new work needs it on. \(remedy)."
    }
}

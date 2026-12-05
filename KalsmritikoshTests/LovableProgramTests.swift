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
}

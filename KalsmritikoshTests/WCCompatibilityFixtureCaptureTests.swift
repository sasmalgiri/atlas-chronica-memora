//
//  WCCompatibilityFixtureCaptureTests.swift
//  KalsmritikoshTests
//
//  CS1 — captures the English compatibility fixture from the code as it
//  stands at the baseline pin. Run once on the baseline; the JSON (attached
//  as "wc-job-workflows-en-baseline.json") is checked in and never
//  regenerated afterwards — later suites compare against it.
//

import Foundation
import Testing
@testable import Kalsmritikosh

@Suite("CS1 — capture the English Work Center baseline")
struct WCCompatibilityFixtureCaptureTests {

    /// The documentation join the factory used before CS1 (persona key inside
    /// the application id, documentation name == job title).
    private func factoryDocumentation(_ job: PersonaJob) -> JobDocumentation? {
        func personaKey(_ label: String) -> String {
            (label.split(separator: "/").first.map(String.init) ?? label)
                .trimmingCharacters(in: .whitespaces).lowercased()
                .replacingOccurrences(of: " ", with: "")
        }
        let appID = job.persona.lowercased()
        return JobDocumentationCatalog.all.first { d in
            appID.contains(personaKey(d.persona)) && d.name.caseInsensitiveCompare(job.title) == .orderedSame
        }
    }

    @Test("Serialize every generated job workflow as the English baseline")
    func capture() throws {
        var out: [WCFixtureJob] = []
        for job in PersonaJobCatalogComposer.allJobs {
            let def = try #require(WCCatalog.jobWorkflow(forJob: job), "no workflow for \(job.id)")
            let source: String = WCAuthoredWorkflows.workflow(forJobID: job.id) != nil ? "authored"
                : (factoryDocumentation(job) != nil ? "documentation" : "capability")
            let label = WCFixtureIO.personaLabels[job.persona] ?? ""
            let docID = JobDocumentationCatalog.doc(personaLabel: label, jobTitle: job.title)?.jobID
            out.append(WCFixtureJob(
                jobID: job.id, persona: job.persona, defID: def.defID, name: def.name,
                definitionPersona: def.persona, purpose: def.purpose, source: source,
                documentationIDByTitle: docID,
                operations: def.operations.map { op in
                    WCFixtureJob.Operation(
                        seq: op.seq, key: op.key, title: op.title, hint: op.hint,
                        postsDocType: op.postsDocType, launchesSurface: op.launchesSurface,
                        fields: op.fields.map { f in
                            WCFixtureJob.Field(key: f.key, label: f.label, kind: f.kind.rawValue, help: f.help,
                                               placeholder: f.placeholder, required: f.required,
                                               options: f.options, mustEqual: f.mustEqual)
                        },
                        gates: op.gates.map(WCFixtureJob.gate))
                }))
        }
        let data = try WCFixtureIO.encode(out)
        Attachment.record(data, named: "wc-job-workflows-en-baseline.json")
        #expect(out.count == PersonaJobCatalogComposer.allJobs.count)
    }
}

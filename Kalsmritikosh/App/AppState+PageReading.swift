//
//  AppState+PageReading.swift
//  Kalsmritikosh
//
//  Owner decision 2026-11-30 — the AI reads page IMAGES of a case's documents as a second reader of the page, in the
//  BACKGROUND after an answer (the person keeps working): the pages the Mac read poorly (every page on Highest Precision),
//  rendered from the document's exact bytes, sent in batches of four that run in parallel (a failed batch does not stop the
//  others), each page stored in the encrypted ledger as soon as its batch returns (v224 ai_page_readings) — so a stopped
//  reading resumes with the pages still missing, and nothing is kept outside the ledger. Progress (pages read of pages
//  planned) is shown in the activity list. The next reading of the case gets each page's AI reading beside the document's
//  own text (AIPageReadingPlan.attaching) and the case picture re-reads that document.
//
//  Sent under the case's AI permission (the case's documents — their page images are the same documents) and the same
//  provider eligibility checks as every document send (OnlineCloudProvider.readPageImages).
//

import Foundation
import os

extension AppState {
    /// Read the planned pages of these document versions from their images. Returns how many pages were read.
    @discardableResult
    func readCasePagesWithAI(versions: Set<UUID>, level: PrecisionChecks.Level) async -> Int {
        guard OnlineSettings.cloudAllowed, let db = database, let objects, let provider = onlineProvider, await provider.isAvailable() else { return 0 }
        let repo = AIPageReadingRepository(database: db)
        let reports = SourcePageReadingService(database: db)
        let resolver = SourceVersionByteResolver(database: db, vault: evidenceVault)
        let byObject: [UUID: Set<UUID>]
        do { byObject = try await objects.sourceVersionsByObject(inSourceVersionIDs: versions) } catch {
            KalsmritikoshLog.app.error("AI page reading: documents not found: \(error.localizedDescription, privacy: .public)")
            return 0
        }
        // The plan: each document version's pages still to read.
        var jobs: [(object: UUID, version: UUID, pages: [Int])] = []
        for (object, vs) in byObject {
            for version in vs.sorted(by: { $0.uuidString < $1.uuidString }) {
                guard let report = try? await reports.report(sourceVersionID: version) else { continue }
                let done = Set((try? await repo.latest(sourceVersionID: version))?.keys.map { $0 } ?? [])
                let pages = AIPageReadingPlan.pages(report: report, level: level, alreadyRead: done)
                if !pages.isEmpty { jobs.append((object, version, pages)) }
            }
        }
        let planned = jobs.reduce(0) { $0 + $1.pages.count }
        guard planned > 0 else { return 0 }
        let activity = BackgroundActivity.begin("AI reading \(planned) page image\(planned == 1 ? "" : "s") of \(jobs.count) document\(jobs.count == 1 ? "" : "s")", total: planned)
        defer { BackgroundActivity.finish(activity) }
        let read = OSAllocatedUnfairLock(initialState: 0)
        let model = OnlineSnapshot.current().model
        for job in jobs {
            if Task.isCancelled { break }
            let resolved: SourceVersionByteResolver.Resolved
            do { resolved = try await resolver.resolve(sourceVersionID: job.version, at: Date()) } catch {
                KalsmritikoshLog.app.error("AI page reading: document bytes not available: \(error.localizedDescription, privacy: .public)")
                continue
            }
            defer { try? FileManager.default.removeItem(at: resolved.cleanupDirectory) }
            let isPDF = resolved.sourceType == .pdf
            guard isPDF || [.png, .jpg, .heic, .tiff, .webp].contains(resolved.sourceType),
                  let bytes = try? Data(contentsOf: resolved.snapshotURL, options: .mappedIfSafe) else { continue }
            let images = ScanRescue.pageImages(bytes: bytes, isPDF: isPDF, pages: job.pages)
            let batches = stride(from: 0, to: images.count, by: AIPageReadingPlan.pagesPerRequest).map {
                Array(images[$0..<min($0 + AIPageReadingPlan.pagesPerRequest, images.count)])
            }
            let fileName = resolved.identityURL.lastPathComponent
            // The torrent way: the batches run in parallel under the AIMD limiter; a failed batch is retried on the next
            // pass (its pages are not in the ledger), the others are kept.
            let results = await AdaptiveConcurrency.mapResults(batches, cap: min(4, AdaptiveConcurrency.aiCap())) { batch in
                let reply = try await provider.readPageImages(batch.map(\.image), fileName: fileName)
                let byPage = AIPageReadingPlan.split(reply, pages: batch.map(\.page))
                for item in batch {
                    guard let text = byPage[item.page] else { continue }
                    try await repo.record(objectID: job.object, sourceVersionID: job.version, page: item.page, text: text,
                                          model: model, imageSHA256: item.sha256, level: level)
                }
                BackgroundActivity.update(activity, done: read.withLock { $0 += batch.count; return $0 })
                return byPage.count
            }
            for case .failure(let error) in results where !(error is CancellationError) {
                KalsmritikoshLog.app.error("AI page reading: a batch failed (retried next time): \(OnlineFailure.scrubbed(String(describing: error)), privacy: .public)")
            }
        }
        return read.withLock { $0 }
    }
}

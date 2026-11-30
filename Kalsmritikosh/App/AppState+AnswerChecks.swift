//
//  AppState+AnswerChecks.swift
//  Kalsmritikosh
//
//  Owner decision 2026-11-30 — the second AI check runs in the background after an answer is shown; the person keeps
//  working and sees, at the front of the app, what it is doing: a live line under the answer (AnswerCheckCenter) and an
//  entry in the activity list (beginProcess / updateProcess / finishProcess, shown by LiveActivityPanel and the Live
//  dashboard). When a check finishes, what it found is recorded beside the answer (answer_checks, v223).
//

import Foundation
import Observation
import os

/// The live state of every second AI check of this launch, by answer — what Ask shows under the answer.
@MainActor @Observable
public final class AnswerCheckCenter {
    public static let shared = AnswerCheckCenter()
    public private(set) var statuses: [UUID: AnswerCheck.Status] = [:]
    /// The activity-list entry of each running check.
    private var processes: [UUID: UUID] = [:]

    public func status(answerID: UUID) -> AnswerCheck.Status? { statuses[answerID] }

    /// How many checks are still running.
    public var running: Int { statuses.values.filter { !$0.isFinished }.count }

    func apply(_ s: AnswerCheck.Status, app: AppState?) {
        statuses[s.answerID] = s
        guard let app else { return }
        let p = s.progress
        if s.isFinished {
            if let pid = processes.removeValue(forKey: s.answerID) { app.finishProcess(pid) }
        } else {
            let pid = processes[s.answerID] ?? {
                let id = app.beginProcess("Second AI check — \u{201C}\(String(s.question.prefix(60)))\u{201D}", total: p.total)
                processes[s.answerID] = id
                return id
            }()
            app.updateProcess(pid, done: p.done, total: p.total)
        }
    }
}

extension AppState {
    /// Owner decision 2026-11-30 — background work in actors and detached tasks (BackgroundActivity) is listed with the
    /// app's own processes, so the person always sees what is running.
    func installBackgroundActivity() {
        // One ordered stream, read by one main-actor task: a process is never finished before it is begun.
        let (events, sink) = AsyncStream.makeStream(of: BackgroundActivity.Event.self, bufferingPolicy: .unbounded)
        BackgroundActivity.install { event in sink.yield(event) }
        Task { @MainActor [weak self] in
            for await event in events {
                guard let self else { return }
                switch event {
                case .begin(let id, let title, let total): self.beginProcess(title, total: total, id: id)
                case .update(let id, let done, let total): self.updateProcess(id, done: done, total: total)
                case .finish(let id): self.finishProcess(id)
                }
            }
        }
    }

    /// Connect the case answer service's second check to the front of the app and to the ledger.
    func installAnswerCheckSink() async {
        guard let service = investigationAnswers else { return }
        // Owner decision 2026-11-30 — the case documents' page images, read by the AI in the background.
        await service.setPageReader { [weak self] versions, level in
            guard let self else { return }
            await self.readCasePagesWithAI(versions: versions, level: level)
        }
        await service.setCheckSink { [weak self] status in
            await MainActor.run { AnswerCheckCenter.shared.apply(status, app: self) }
            guard case .finished(let outcome, let summary, let decided) = status.step else { return }
            guard let ledger = await MainActor.run(body: { self?.answerLedger }) else { return }
            do {
                try await ledger.recordCheck(answerID: status.answerID, outcome: outcome, level: status.level, reason: status.reason,
                                             summary: summary, decidedBody: decided)
            } catch {
                KalsmritikoshLog.brain.error("second AI check not recorded: \(error.localizedDescription, privacy: .public)")
            }
        }
    }
}

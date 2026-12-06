//
//  TranscriptionQualityTests.swift
//  KalsmritikoshTests
//
//  Love programme L9 (owner 2026-12-06: "recordings are transcribed well on the Mac, without Google") — a measured run:
//  interview-like scripts (names, dates, amounts, references) are spoken by the Mac's own voices into audio files, then
//  transcribed on this Mac by the app's transcriber (the same pieced path a long recording takes), and the word error rate
//  against the script is printed as L9 lines (recorded in docs/evidence/TRANSCRIPTION_L9.md). Synthetic speech is clean;
//  real recordings (phones, rooms, overlapping speakers) score worse — this measures the floor, not a promise. Switched on
//  only when `TranscriptionQuality.requested` is true for a run; never on hosted CI.
//

import AVFoundation
import Foundation
import Speech
import Testing
@testable import Kalsmritikosh

enum TranscriptionQuality {
    /// Set to true for a measured run; committed false.
    static let requested = false
}

@Suite("L9 on-device transcription quality", .serialized)
struct TranscriptionQualityTests {

    static let script = """
    This is the interview of Asha Rao on the fourth of March twenty twenty six. Asha Rao is the accounts payable manager at \
    Harbour Supplies. She says the invoice from Northside Roofing for one thousand dollars was paid on the fourth of March and \
    again on the ninth of March. The second payment used the same invoice number, seven seven. Daniel Okafor approved both \
    payments. The finance team noticed the second payment on the twelfth of March and asked the bank to recall it. \
    Asha Rao says she did not know the invoice had already been paid.
    """

    /// Words, lower-cased, without punctuation (numbers kept as written).
    static func words(_ s: String) -> [String] {
        s.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
    }

    /// Word error rate: (substitutions + deletions + insertions) / reference words.
    static func wordErrorRate(reference: [String], hypothesis: [String]) -> Double {
        guard !reference.isEmpty else { return hypothesis.isEmpty ? 0 : 1 }
        var prev = Array(0...hypothesis.count)
        for (i, r) in reference.enumerated() {
            var cur = [i + 1] + Array(repeating: 0, count: hypothesis.count)
            for (j, h) in hypothesis.enumerated() {
                cur[j + 1] = min(prev[j + 1] + 1, cur[j] + 1, prev[j] + (r == h ? 0 : 1))
            }
            prev = cur
        }
        return Double(prev[hypothesis.count]) / Double(reference.count)
    }

    @Test("Word error rate is the edit distance over reference words")
    func werArithmetic() {
        #expect(Self.wordErrorRate(reference: ["a", "b", "c", "d"], hypothesis: ["a", "x", "c", "d"]) == 0.25)
        #expect(Self.wordErrorRate(reference: ["a", "b"], hypothesis: ["a", "b"]) == 0)
        #expect(Self.wordErrorRate(reference: ["a", "b"], hypothesis: []) == 1)
    }

    /// Speak `text` with `voice` into one audio file, sentence by sentence (the synthesizer ends a buffer stream at a sentence).
    static func speak(_ text: String, voice: AVSpeechSynthesisVoice?, to url: URL) async throws {
        final class Writer: @unchecked Sendable {
            let lock = NSLock(); var file: AVAudioFile?; var error: Error?
        }
        let w = Writer()
        let sentences = text.components(separatedBy: ". ").map { $0.hasSuffix(".") ? $0 : $0 + "." }.filter { $0.count > 1 }
        for sentence in sentences {
            let synth = AVSpeechSynthesizer()
            let utterance = AVSpeechUtterance(string: sentence)
            utterance.voice = voice
            final class Once: @unchecked Sendable { let lock = NSLock(); var done = false }
            let once = Once()
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
                synth.write(utterance) { buffer in
                    guard let pcm = buffer as? AVAudioPCMBuffer else { return }
                    if pcm.frameLength == 0 {
                        once.lock.lock(); let first = !once.done; once.done = true; once.lock.unlock()
                        if first { w.lock.lock(); let e = w.error; w.lock.unlock(); if let e { c.resume(throwing: e) } else { c.resume() } }
                        return
                    }
                    w.lock.lock(); defer { w.lock.unlock() }
                    do {
                        if w.file == nil {
                            w.file = try AVAudioFile(forWriting: url, settings: pcm.format.settings, commonFormat: pcm.format.commonFormat,
                                                     interleaved: pcm.format.isInterleaved)
                        }
                        try w.file?.write(from: pcm)
                    } catch { w.error = error }
                }
            }
            _ = synth
        }
    }

    /// Apple's newer on-device recogniser (SpeechAnalyzer with the SpeechTranscriber module, macOS 26) on the same file.
    @available(macOS 26, *)
    static func analyzerTranscribe(_ url: URL) async throws -> String {
        guard let locale = await Speech.SpeechTranscriber.supportedLocale(equivalentTo: Locale(identifier: "en-US")) else {
            throw ASRError("SpeechAnalyzer has no English model on this Mac")
        }
        let module = Speech.SpeechTranscriber(locale: locale, preset: .transcription)
        if let request = try await AssetInventory.assetInstallationRequest(supporting: [module]) { try await request.downloadAndInstall() }
        let file = try AVAudioFile(forReading: url)
        let analyzer = SpeechAnalyzer(modules: [module])
        let collector = Task { () -> String in
            var out: [String] = []
            for try await r in module.results { out.append(String(r.text.characters)) }
            return out.joined(separator: " ")
        }
        if let last = try await analyzer.analyzeSequence(from: file) {
            try await analyzer.finalizeAndFinish(through: last)
        } else {
            await analyzer.cancelAndFinishNow()
        }
        return try await collector.value
    }

    @Test(.enabled(if: TranscriptionQuality.requested && ProcessInfo.processInfo.environment["KALS_HOSTED_CI"] == nil),
          .timeLimit(.minutes(60)))
    func measureOnDevice() async throws {
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent("l9-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: temp) }
        let english = AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix("en") }
        var voices: [AVSpeechSynthesisVoice] = []
        for lang in ["en-US", "en-GB", "en-IN", "en-AU"] {
            if let v = english.first(where: { $0.language == lang }) { voices.append(v) }
        }
        let transcriber = PiecedTranscriber(base: SpeechTranscriber())
        let reference = Self.words(Self.script)
        var total = 0.0, analyzerTotal = 0.0
        for v in voices {
            let url = temp.appendingPathComponent("interview-\(v.language).caf")
            try await Self.speak(Self.script, voice: v, to: url)
            let seconds = await PiecedTranscriber.duration(url) ?? 0
            let text = try await transcriber.transcribe(audioAt: url)
            let wer = Self.wordErrorRate(reference: reference, hypothesis: Self.words(text))
            total += wer
            print("L9 voice=\(v.language) (\(v.name)) seconds=\(Int(seconds)) wer=\(String(format: "%.1f%%", wer * 100))")
            print("L9 text \(v.language): \(text.prefix(400))")
            if #available(macOS 26, *) { do {
                let newer = try await Self.analyzerTranscribe(url)
                let w2 = Self.wordErrorRate(reference: reference, hypothesis: Self.words(newer))
                analyzerTotal += w2
                print("L9 analyzer voice=\(v.language) wer=\(String(format: "%.1f%%", w2 * 100))")
                print("L9 analyzer text \(v.language): \(newer.prefix(400))")
            } catch {
                print("L9 analyzer voice=\(v.language) unavailable: \(error)")
            } }
        }
        // A long recording (over 7 minutes): the pieced path — overlapping 5-minute pieces, each word kept once.
        if let v = voices.first {
            let long = Array(repeating: Self.script, count: 18).joined(separator: " ")
            let url = temp.appendingPathComponent("long-\(v.language).caf")
            try await Self.speak(long, voice: v, to: url)
            let seconds = await PiecedTranscriber.duration(url) ?? 0
            let clock = ContinuousClock(), t = clock.now
            let text = try await transcriber.transcribe(audioAt: url)
            let took = clock.now - t
            let wer = Self.wordErrorRate(reference: Self.words(long), hypothesis: Self.words(text))
            print("L9 long voice=\(v.language) seconds=\(Int(seconds)) pieces=\(PiecedTranscriber.pieces(duration: seconds).count) wer=\(String(format: "%.1f%%", wer * 100)) took=\(took.components.seconds) s")
        }
        if !voices.isEmpty { print("L9 analyzer mean wer=\(String(format: "%.1f%%", analyzerTotal / Double(voices.count) * 100))") }
        if !voices.isEmpty { print("L9 mean wer=\(String(format: "%.1f%%", total / Double(voices.count) * 100)) voices=\(voices.count)") }
        #expect(!voices.isEmpty, "the Mac has English voices to speak the script")
    }
}

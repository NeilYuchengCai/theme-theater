import Foundation
import AVFoundation
import Combine

/// Speaks instructions live and produces audio files that are mixed into the
/// recorded video, so the guidance is audible on playback even offline.
/// Offline synthesis uses AVSpeechSynthesizer.write(_:toBufferCallback:),
/// capturing PCM buffers into a WAV file via AVAudioFile.
final class GuidanceManager: ObservableObject {

    static let shared = GuidanceManager()
    private let liveSynthesizer = AVSpeechSynthesizer()
    private let storage = StorageManager.shared

    @Published var isSpeaking = false
    @Published var lastSpoken = ""

    private var voiceIdentifier: String?

    private init() { configureAudioSession() }

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetooth])
        try? session.setActive(true)
    }

    func setVoice(_ identifier: String?) { voiceIdentifier = identifier }

    private func makeUtterance(_ text: String) -> AVSpeechUtterance {
        let u = AVSpeechUtterance(string: text)
        u.rate = AVSpeechUtteranceDefaultSpeechRate * 0.92
        u.pitchMultiplier = 1.0
        u.volume = 1.0
        u.postUtteranceDelay = 0.35
        if let id = voiceIdentifier, let v = AVSpeechSynthesisVoice(identifier: id) {
            u.voice = v
        } else {
            u.voice = AVSpeechSynthesisVoice(language: "zh-CN") ?? AVSpeechSynthesisVoice(language: "zh")
        }
        return u
    }

    // MARK: - Live speech

    func speak(_ text: String) {
        guard !text.isEmpty else { return }
        lastSpoken = text
        isSpeaking = true
        liveSynthesizer.speak(makeUtterance(text))
    }

    func stop() {
        liveSynthesizer.stopSpeaking(at: .immediate)
        isSpeaking = false
    }

    // MARK: - Offline synthesis into a file

    /// Writes each guidance line into a WAV audio file using the system speech
    /// engine, then merges them into one track. The result is a temporary
    /// plaintext file used only during video composition and wiped afterwards.
    func synthesizeToFile(lines: [String], name: String) async -> URL? {
        var segments: [URL] = []
        for (i, line) in lines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            let url = storage.tempURL(for: "tts-\(name)-\(i)-\(UUID().uuidString).wav")
            if await SpeechFileWriter.write(makeUtterance(trimmed), to: url) { segments.append(url) }
        }
        guard !segments.isEmpty else { return nil }
        let merged = storage.tempURL(for: "tts-merged-\(name)-\(UUID().uuidString).m4a")
        mergeAudioFiles(segments, to: merged)
        for s in segments { try? FileManager.default.removeItem(at: s) }
        return merged
    }

    private func mergeAudioFiles(_ inputs: [URL], to output: URL) {
        let composition = AVMutableComposition()
        guard let audioTrack = composition.addMutableTrack(
            withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid
        ) else { return }
        var cursor = CMTime.zero
        for input in inputs {
            let asset = AVAsset(url: input)
            guard let track = asset.tracks(withMediaType: .audio).first else { continue }
            let range = CMTimeRange(start: .zero, duration: track.timeRange.duration)
            try? audioTrack.insertTimeRange(range, of: track, at: cursor)
            cursor = CMTimeAdd(cursor, range.duration)
        }
        guard let exporter = AVAssetExportSession(
            asset: composition, presetName: AVAssetExportPresetAppleM4A
        ) else { return }
        exporter.outputURL = output
        exporter.outputFileType = .m4a
        exporter.shouldOptimizeForNetworkUse = false
        let done = DispatchSemaphore(value: 0)
        exporter.exportAsynchronously { done.signal() }
        done.wait()
    }
}

// MARK: - Offline PCM writer

private final class SpeechFileWriter: NSObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private var audioFile: AVAudioFile?
    private var finished = false
    private let lock = NSLock()
    private var completion: ((Bool) -> Void)?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    static func write(_ utterance: AVSpeechUtterance, to url: URL) async -> Bool {
        await withCheckedContinuation { cont in
            let writer = SpeechFileWriter()
            let lock = NSLock()
            var resumed = false
            writer.completion = { ok in
                lock.lock()
                if resumed { lock.unlock(); return }
                resumed = true
                lock.unlock()
                cont.resume(returning: ok)
            }
            writer.start(utterance, url: url)
            // Safety: never hang the pipeline if the delegate callback is missed.
            DispatchQueue.global().asyncAfter(deadline: .now() + 30) {
                lock.lock()
                if resumed { lock.unlock(); return }
                resumed = true
                lock.unlock()
                cont.resume(returning: false)
            }
        }
    }

    private func start(_ utterance: AVSpeechUtterance, url: URL) {
        synthesizer.write(utterance) { [weak self] buffer in
            guard let self else { return }
            self.lock.lock()
            defer { self.lock.unlock() }
            do {
                if self.audioFile == nil {
                    let settings: [String: Any] = [
                        AVSampleRateKey: buffer.format.sampleRate,
                        AVNumberOfChannelsKey: buffer.format.channelCount,
                        AVLinearPCMBitDepthKey: 16,
                        AVLinearPCMIsFloatKey: false,
                        AVLinearPCMIsBigEndianKey: false,
                        AVFormatIDKey: kAudioFormatLinearPCM,
                    ]
                    self.audioFile = try AVAudioFile(forWriting: url, settings: settings)
                }
                try self.audioFile?.write(from: buffer as! AVAudioPCMBuffer)
            } catch {
                // Keep going; partial audio is still usable.
            }
        }
    }

    func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {
        lock.lock()
        finished = true
        audioFile = nil
        lock.unlock()
        completion?(true)
        completion = nil
    }

    func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didCancel utterance: AVSpeechUtterance
    ) {
        lock.lock()
        audioFile = nil
        lock.unlock()
        completion?(false)
        completion = nil
    }
}

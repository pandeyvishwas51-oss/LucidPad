import AppKit
import AVFoundation

/// One tap starts a recording and the next one stops it. Screen and voice are apart, so both can run at once.
final class Recorder: NSObject, AVAudioRecorderDelegate {
    static let shared = Recorder()
    private var movie: Process?, movieFile: URL?, stopping = false, voice: AVAudioRecorder?
    /// Told when a recording begins or ends, so the menu bar can show it.
    var changed: () -> Void = {}, failed: (ActionKind, String) -> Void = { _, _ in }, saved: (URL) -> Void = { NSWorkspace.shared.activateFileViewerSelecting([$0]) }
    var folder = FileManager.default.urls(for: .moviesDirectory, in: .userDomainMask)[0].appendingPathComponent("Recordings")
    /// The check records only a corner of the screen, without sound.
    #if STRESS
    var only: [String]?
    #else
    private let only: [String]? = nil
    #endif
    var screenOn: Bool { movie != nil && !stopping }
    var voiceOn: Bool { voice != nil }
    var active: Bool { screenOn || voiceOn }
    func isOn(_ k: ActionKind) -> Bool { k == .recordScreen ? screenOn : k == .recordVoice ? voiceOn : false }
    /// What the pad says right after the tap.
    func says(_ k: ActionKind) -> String? { k == .recordScreen ? (screenOn ? "Recording screen" : "Screen saved") : k == .recordVoice ? (voiceOn ? "Recording voice" : "Voice saved") : nil }

    func file(_ name: String, _ ext: String) throws -> URL {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd HH.mm.ss"
        return folder.appendingPathComponent("\(name) \(f.string(from: Date())).\(ext)")
    }
    func toggle(_ k: ActionKind) -> Runner.Problem? { k == .recordScreen ? screen() : speak() }

    private func screen() -> Runner.Problem? {
        if let m = movie { if !stopping { stopping = true; m.interrupt(); changed() }; return nil }
        if only == nil {
            guard CGPreflightScreenCaptureAccess() else { CGRequestScreenCaptureAccess(); return .reason("Allow \(appName) under Screen Recording in System Settings, then open \(appName) again") }
            if AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined { AVCaptureDevice.requestAccess(for: .audio) { _ in }; return .reason("Answer the microphone question, then tap again") }
        }
        guard let u = try? file("Screen", "mov") else { return .reason("The Recordings folder can't be made") }
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        // With your voice when the microphone is allowed, and silent otherwise.
        p.arguments = ["-v", "-x"] + (only ?? (AVCaptureDevice.authorizationStatus(for: .audio) == .authorized ? ["-g"] : [])) + [u.path]
        p.standardInput = Pipe(); p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice
        p.terminationHandler = { [weak self] _ in DispatchQueue.main.async { self?.movieEnded() } }
        do { try p.run() } catch { return .reason("The recording didn't start") }
        movie = p; movieFile = u; stopping = false; changed(); return nil
    }
    private func movieEnded() {
        guard movie != nil, let u = movieFile else { return }; movie = nil; movieFile = nil; stopping = false; changed()
        let size = (try? FileManager.default.attributesOfItem(atPath: u.path)[.size] as? Int) ?? 0
        if size > 0 { saved(u) } else { failed(.recordScreen, "Nothing was recorded. Check Screen Recording in System Settings") }
    }

    /// Small files at a quality made for speech, in the format every phone and WhatsApp can play.
    static let speech: [String: Any] = [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 48000, AVNumberOfChannelsKey: 1, AVEncoderBitRateKey: 96000]
    private func speak() -> Runner.Problem? {
        if let v = voice { voice = nil; v.stop(); changed(); saved(v.url); return nil }
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized: break
        case .notDetermined: AVCaptureDevice.requestAccess(for: .audio) { _ in }; return .reason("Answer the microphone question, then tap again")
        default: return .reason("Allow \(appName) under Microphone in System Settings")
        }
        guard let u = try? file("Voice", "m4a"), let r = try? AVAudioRecorder(url: u, settings: Self.speech) else { return .reason("The recording didn't start") }
        r.delegate = self; guard r.record() else { return .reason("The microphone didn't start") }
        voice = r; changed(); return nil
    }
    func audioRecorderEncodeErrorDidOccur(_ r: AVAudioRecorder, error: Error?) { DispatchQueue.main.async { [self] in if voice === r { voice = nil; changed(); failed(.recordVoice, "The recording stopped early") } } }

    /// Before quitting: whatever was recorded is finished and kept.
    func finish() {
        if let v = voice { voice = nil; v.stop() }
        if let m = movie { movie = nil; if !stopping { m.interrupt() }; let end = Date().addingTimeInterval(8); while m.isRunning, Date() < end { usleep(50_000) } }
    }
}

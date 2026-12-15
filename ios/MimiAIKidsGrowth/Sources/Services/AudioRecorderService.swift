import AVFoundation
import Foundation
import Speech

/// 声音成长档案核心服务：录音、播放、进度控制与非破坏性语音转文字
@MainActor
final class AudioRecorderService: NSObject, ObservableObject, AVAudioRecorderDelegate, AVAudioPlayerDelegate {
    @Published var isRecording = false
    @Published var isPlaying = false
    @Published var recordingDuration: TimeInterval = 0
    @Published var playbackProgress: Double = 0
    @Published var playbackDuration: TimeInterval = 0
    @Published var activePlayingPath: String?

    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var timer: Timer?
    private var currentRecordingURL: URL?

    func startRecording() throws -> URL {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
        try session.setActive(true)

        let fileName = "voice_\(UUID().uuidString).m4a"
        let url = FileStorageManager.shared.fileURL(for: "\(FileStorageManager.Subfolder.voices.rawValue)/\(fileName)")

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        recorder = try AVAudioRecorder(url: url, settings: settings)
        recorder?.delegate = self
        recorder?.record()

        currentRecordingURL = url
        isRecording = true
        recordingDuration = 0
        startTimer()
        return url
    }

    func stopRecording() -> (url: URL, duration: TimeInterval)? {
        recorder?.stop()
        stopTimer()
        isRecording = false
        guard let url = currentRecordingURL else { return nil }
        let duration = recordingDuration
        currentRecordingURL = nil
        return (url, duration)
    }

    func play(relativePath: String) throws {
        stopPlayback()
        let url = FileStorageManager.shared.fileURL(for: relativePath)
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw AppError.storageFailure("原始录音文件不存在")
        }
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .default)
        try session.setActive(true)

        player = try AVAudioPlayer(contentsOf: url)
        player?.delegate = self
        player?.prepareToPlay()
        player?.play()

        activePlayingPath = relativePath
        playbackDuration = player?.duration ?? 0
        playbackProgress = 0
        isPlaying = true
        startTimer()
    }

    func togglePlayPause() {
        guard let player else { return }
        if player.isPlaying {
            player.pause()
            isPlaying = false
            stopTimer()
        } else {
            player.play()
            isPlaying = true
            startTimer()
        }
    }

    func seek(to fraction: Double) {
        guard let player, player.duration > 0 else { return }
        player.currentTime = max(0, min(player.duration, player.duration * fraction))
        playbackProgress = player.currentTime / player.duration
    }

    func stopPlayback() {
        player?.stop()
        player = nil
        isPlaying = false
        activePlayingPath = nil
        playbackProgress = 0
        stopTimer()
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.isPlaying = false
            self.playbackProgress = 0
            self.stopTimer()
        }
    }

    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if self.isRecording {
                    self.recordingDuration = self.recorder?.currentTime ?? self.recordingDuration
                }
                if self.isPlaying, let player = self.player, player.duration > 0 {
                    self.playbackProgress = player.currentTime / player.duration
                }
            }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    /// 本地语音转文字（失败绝不影响原始录音）
    func transcribeAudio(relativePath: String) async -> String? {
        let url = FileStorageManager.shared.fileURL(for: relativePath)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }

        let authStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
        guard authStatus == .authorized else { return nil }
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN")),
              recognizer.isAvailable else { return nil }

        let request = SFSpeechURLRecognitionRequest(url: url)
        request.shouldReportPartialResults = false

        return await withCheckedContinuation { continuation in
            recognizer.recognitionTask(with: request) { result, error in
                if let result, result.isFinal {
                    continuation.resume(returning: result.bestTranscription.formattedString)
                } else if error != nil {
                    continuation.resume(returning: nil)
                }
            }
        }
    }
}

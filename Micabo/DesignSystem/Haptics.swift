import UIKit
import AVFoundation

/// One place for every vibration in the app, so the feel stays consistent.
enum Haptics {
    static var isEnabled = true

    /// Light tap: buttons and small presses.
    static func tap() { impact(.light) }

    /// Selection tick: options, tabs, chips, pickers.
    static func selection() {
        guard isEnabled else { return }
        let generator = UISelectionFeedbackGenerator()
        generator.prepare()
        generator.selectionChanged()
    }

    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle, intensity: CGFloat = 1) {
        guard isEnabled else { return }
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred(intensity: intensity)
    }

    /// Correct answer, step finished.
    static func success() { notify(.success) }

    /// Almost right.
    static func warning() { notify(.warning) }

    /// Wrong answer.
    static func error() { notify(.error) }

    private static func notify(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        guard isEnabled else { return }
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(type)
    }
}

/// Speaks Chinese with the system voice. Placeholder for real recorded audio.
final class Speaker {
    static let shared = Speaker()
    var isEnabled = true
    private let synthesizer = AVSpeechSynthesizer()
    private var sessionReady = false

    /// Lesson audio is the point of the app: it must play even when the ring switch is on silent.
    private func prepareSession() {
        guard !sessionReady else { return }
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true)
            sessionReady = true
        } catch {
            sessionReady = false
        }
    }

    func say(_ text: String, slow: Bool = false) {
        guard isEnabled else { return }
        prepareSession()
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "zh-CN")
        utterance.volume = 1
        utterance.rate = slow ? 0.25 : 0.42
        synthesizer.speak(utterance)
    }
}

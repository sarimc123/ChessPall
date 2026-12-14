import AVFoundation
import ChessKit

/// Move / capture / error / success sounds (Lichess "standard" set in Resources/Sounds). Mute in Settings.
@MainActor
final class SoundPlayer {
    static let shared = SoundPlayer()

    enum Sound: String, CaseIterable {
        case move = "Move", capture = "Capture", error = "Error", success = "Confirmation"
    }

    private var players: [Sound: AVAudioPlayer] = [:]

    private init() {
        for sound in Sound.allCases {
            let url = Bundle.main.url(forResource: sound.rawValue, withExtension: "mp3")
                ?? Bundle.main.url(forResource: sound.rawValue, withExtension: "mp3", subdirectory: "Sounds")
            if let url, let player = try? AVAudioPlayer(contentsOf: url) {
                player.prepareToPlay()
                players[sound] = player
            }
        }
    }

    private var isOn: Bool {
        UserDefaults.standard.object(forKey: SettingsKeys.soundOn) as? Bool ?? true
    }

    func play(_ sound: Sound) {
        guard isOn, let player = players[sound] else { return }
        player.currentTime = 0
        player.play()
    }

    func play(for move: Move) {
        if case .capture = move.result { play(.capture) } else { play(.move) }
    }
}

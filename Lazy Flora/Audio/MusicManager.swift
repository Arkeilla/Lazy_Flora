import AVFoundation
import Combine   // ObservableObject and @Published live here
import SwiftUI

/// Plays looping background music and remembers the volume between launches.
/// Volume 0 means muted.
final class MusicManager: ObservableObject {
    static let shared = MusicManager()

    private var player: AVAudioPlayer?
    private let volumeKey = "musicVolume"
    private let lastVolumeKey = "musicLastVolume"

    /// 0.0 (muted) ... 1.0 (full). Changing it updates the player and saves it.
    @Published var volume: Float {
        didSet {
            player?.volume = volume
            UserDefaults.standard.set(volume, forKey: volumeKey)
            if volume > 0 {
                lastNonZeroVolume = volume
                UserDefaults.standard.set(volume, forKey: lastVolumeKey)
            }
        }
    }

    /// The volume to go back to when un-muting.
    private var lastNonZeroVolume: Float

    var isMuted: Bool { volume == 0 }

    private init() {
        let defaults = UserDefaults.standard
        // First launch: default to 60%.
        volume = defaults.object(forKey: volumeKey) == nil ? 0.6 : defaults.float(forKey: volumeKey)
        let last = defaults.float(forKey: lastVolumeKey)
        lastNonZeroVolume = last > 0 ? last : 0.6
    }

    /// Call once (e.g. when the main menu appears). Safe to call again.
    /// Put your music file in the Xcode project and change the name/extension here.
    func start(fileName: String = "background", fileExtension: String = "mp3") {
        if let player = player {
            if !player.isPlaying { player.play() }
            return
        }
        guard let url = Bundle.main.url(forResource: fileName, withExtension: fileExtension) else {
            print("MusicManager: couldn't find \(fileName).\(fileExtension) in the app bundle")
            return
        }
        do {
            #if os(iOS)
            // iPhone/iPad only: .ambient respects the silent switch and doesn't stop
            // the player's own music/podcasts. Macs don't have audio sessions, so
            // this block is skipped there and the music just plays.
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            #endif

            let newPlayer = try AVAudioPlayer(contentsOf: url)
            newPlayer.numberOfLoops = -1      // loop forever
            newPlayer.volume = volume
            newPlayer.prepareToPlay()
            newPlayer.play()
            player = newPlayer
        } catch {
            print("MusicManager error: \(error)")
        }
    }

    /// Speaker button: mute, or restore the last volume.
    func toggleMute() {
        volume = isMuted ? lastNonZeroVolume : 0
    }
}

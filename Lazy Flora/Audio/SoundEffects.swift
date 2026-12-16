//
//  SoundEffects.swift
//  Lazy Flora
//
//  Created by JIMI HUANG on 12/16/26.
//


import AVFoundation
import Combine
import SwiftUI

/// Short button sounds, with their own volume (separate from the music).
/// Volume 0 means sound effects are muted.
final class SoundEffects: ObservableObject {
    static let shared = SoundEffects()

    private var tapPlayer: AVAudioPlayer?
    private let volumeKey = "sfxVolume"
    private let lastVolumeKey = "sfxLastVolume"

    /// 0.0 (muted) ... 1.0 (full). Saved between launches.
    @Published var volume: Float {
        didSet {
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
        volume = defaults.object(forKey: volumeKey) == nil ? 0.7 : defaults.float(forKey: volumeKey)
        let last = defaults.float(forKey: lastVolumeKey)
        lastNonZeroVolume = last > 0 ? last : 0.7

        // Load the sound once at startup so taps play instantly.
        // Looks for a file named "tap" with any of these extensions.
        for ext in ["wav", "caf", "m4a", "mp3"] {
            if let url = Bundle.main.url(forResource: "tap", withExtension: ext) {
                tapPlayer = try? AVAudioPlayer(contentsOf: url)
                tapPlayer?.prepareToPlay()
                break
            }
        }
        if tapPlayer == nil {
            print("SoundEffects: couldn't find a 'tap' sound file in the app bundle")
        }
    }

    /// Play the button sound (does nothing when muted).
    func playTap() {
        guard volume > 0, let player = tapPlayer else { return }
        player.volume = volume
        player.currentTime = 0      // restart from the beginning, so fast taps each make a sound
        player.play()
    }

    /// Speaker button: mute, or restore the last volume.
    func toggleMute() {
        volume = isMuted ? lastNonZeroVolume : 0
    }
}

extension View {
    /// Add after any Button to make it play the tap sound:
    ///   Button("Play") { ... }.clickSound()
    func clickSound() -> some View {
        simultaneousGesture(
            TapGesture().onEnded { SoundEffects.shared.playTap() }
        )
    }
}
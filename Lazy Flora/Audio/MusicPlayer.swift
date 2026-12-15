//
//  MusicPlayer.swift
//  Lazy Flora
//
//  Created by JIMI HUANG on 12/12/26.
//
import AVFoundation

final class MusicPlayer {
    static let shared = MusicPlayer()
    private init() {}
    private var player: AVAudioPlayer?
    private let normalVolume: Float = 0.4
    
    func play(fileName: String = "music", fileExtension: String = "mp3") {
        if let existing = player {
            if !existing.isPlaying { existing.play() }
                return
            }

            guard let url = Bundle.main.url(forResource: fileName, withExtension: fileExtension) else {
                print("Music file not found: \(fileName).\(fileExtension). Is it in the project and added to the app target?")
                return
            }

            #if os(iOS)
            // .ambient lets other apps' audio mix in, and respects the silent switch.
            try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
            try? AVAudioSession.sharedInstance().setActive(true)
            #endif

            do {
                let newPlayer = try AVAudioPlayer(contentsOf: url)
                newPlayer.numberOfLoops = -1     // -1 means loop forever
                newPlayer.volume = normalVolume
                newPlayer.prepareToPlay()
                newPlayer.play()
                player = newPlayer
            } catch {
                print("Could not play music: \(error)")
            }
        }
    func pause() {
        guard let p = player, p.isPlaying else {return}
        p.setVolume(0, fadeDuration: 0.4)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45, execute: p.pause)
    }
    func resume() {
        guard let p = player else {
            play()
            return
        }
        p.volume = 0
        p.play()
        p.setVolume(normalVolume, fadeDuration: 0.45)

    }
}


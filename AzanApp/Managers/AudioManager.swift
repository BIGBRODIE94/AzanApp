//
//  AudioManager.swift
//  AzanApp
//

import Foundation
import AVFoundation

class AudioManager {
    private var player: AVAudioPlayer?
    
    private var adhanURL: URL? {
        if let url = Bundle.main.url(forResource: "azan", withExtension: "mp3") {
            return url
        }
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?.appendingPathComponent("azan.mp3")
    }
    
    func playAdhan() {
        Task {
            await ensureAdhanFile()
            guard let url = adhanURL, FileManager.default.fileExists(atPath: url.path) else {
                print("Adhan audio file not found")
                return
            }
            
            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playback, mode: .default)
                try session.setActive(true)
                
                player = try AVAudioPlayer(contentsOf: url)
                player?.play()
            } catch {
                print("Playback error: \(error)")
            }
        }
    }
    
    private func ensureAdhanFile() async {
        let downloadURL = "https://raw.githubusercontent.com/abodehq/Athan-MP3/master/Sounds/Athan%20Makkah.mp3"
        
        if let bundleURL = Bundle.main.url(forResource: "azan", withExtension: "mp3") {
            return
        }
        
        let docsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let destURL = docsURL.appendingPathComponent("azan.mp3")
        
        guard !FileManager.default.fileExists(atPath: destURL.path) else { return }
        
        guard let url = URL(string: downloadURL) else { return }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            try data.write(to: destURL)
        } catch {
            print("Download error: \(error)")
        }
    }
}

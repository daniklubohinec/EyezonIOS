//
//  VoicePlayer.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 03.05.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation
import AVFoundation

final class VoicePlayer {
    static let shared = VoicePlayer()
    var player = AVPlayer(playerItem: nil)
    private var handlers: [URL: (Bool) -> Void] = [:]
    
    private init() { }
    
    func addHandler(value: @escaping (Bool) -> Void, for url: URL) {
        handlers[url] = value
    }
    
    func replaceCurrentItem(with item: AVPlayerItem?) {
        var currentItemURL: URL?
        if let url = (player.currentItem?.asset as? AVURLAsset)?.url {
            currentItemURL = url
        }
        player.replaceCurrentItem(with: item)
        handlers.forEach { key, value in
            value(key == currentItemURL)
        }
    }
}

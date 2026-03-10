//
//  Bitrate.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 20.10.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation
import RxSwift

struct Bitrate: Codable {
    var audioRate: Int = 64 * 1024
    var videoRate: Int
    
    private enum CodingKeys: String, CodingKey {
        case audioRate = "AUDIO_RATE"
        case videoRate = "VIDEO_RATE"
    }
}

//
//  VideoRequestPayload.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 07.03.2022.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation

struct VideoRequestPayload: Codable {
    let dialogId: String
    let status: VideoRequestStatus
}

struct SendSubtitlePayload: Codable {
    let dialogId: String
    let text: String
}

struct SetSubtitlesStatusPayload: Codable {
    let dialogId: String
    let status: String
    let streamName: String?
}

struct SubtitleReqeustedPayload: Codable {
    let dialogId: String
}

struct SubtitleCanceledPayload: Codable {
    let dialogId: String
}

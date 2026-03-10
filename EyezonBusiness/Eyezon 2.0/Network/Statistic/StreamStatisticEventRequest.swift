//
//  StreamStatisticEventRequest.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 19.08.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation

struct StreamStatisticsRequest: Codable {
    var type: String?
    var params: StreamStatisticsParamsRequest?
}

struct StreamStatisticsParamsRequest: Codable {
    var sessionId: Int?
    var streamId: Int?
    var buttonId: Int?
    var linkId: Int?
    var streamRecordingUrl: String?
    var subtitleText: String?
    var userId: Int?
    
    var params: [String: Any] {
        [
            "sessionId": sessionId ?? NSNull(),
            "streamId": streamId ?? NSNull(),
            "buttonId": buttonId ?? NSNull(),
            "linkId": linkId ?? NSNull(),
            "streamRecordingUrl": streamRecordingUrl ?? NSNull(),
            "subtitleText": subtitleText ?? NSNull(),
            "userId": userId ?? NSNull()
        ]
    }
}

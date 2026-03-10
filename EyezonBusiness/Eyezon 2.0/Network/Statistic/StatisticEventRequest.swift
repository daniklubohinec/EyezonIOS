//
//  StatisticEventRequest.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 19.08.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation

struct StatisticEventRequest: Codable {
    var type: String?
    var params: StatisticEventParams?
}

struct StatisticEventParams: Codable {
    var sessionId: Int?
    var userState: String?
    var userId: Int?
    var streamId: Int?
    var clientVkNotifications: Bool?
    var clientEmailNotifications: Bool?
    var clientSessionParticipantState: ParticipantState?
    
    var params: [String: Any] {
        [
            "sessionId": sessionId ?? NSNull(),
            "userState": userState ?? NSNull(),
            "userId": userId ?? NSNull(),
            "streamId": streamId ?? NSNull(),
            "clientVkNotifications": clientVkNotifications ?? NSNull(),
            "clientEmailNotifications": clientEmailNotifications ?? NSNull(),
            "clientSessionParticipantState": clientSessionParticipantState ?? NSNull()
        ]
    }
    
}

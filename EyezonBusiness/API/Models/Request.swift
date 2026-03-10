//
//  Request.swift
//  EyezonBusiness
//
//  Created by  MoreBlood on 8/1/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

enum RequestType: String, Codable {
    case attention
    case question
}

class Request: RequsetPortProtocol, Codable {
    
    var userId: String = ""
    var hash: String?
    var closed: Bool = false
    var message: String?
    var answered: Bool = false
    var requestType: RequestType = .attention
    var timeToStayAlive: Int?
    var _id: String = ""
    var time: String?
    var timeRaw: Date = Date()
    var distance: Float?
    var user: User?
    var answersCount: Int = 0
    
    init() {}
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        userId = try container.decode(String.self, forKey: .userId)
        hash = (try? container.decode(String.self, forKey: .hash))
        closed = (try? container.decode(Bool.self, forKey: .closed)) ?? false
        message = (try? container.decode(String.self, forKey: .message))
        answered = (try? container.decode(Bool.self, forKey: .answered)) ?? false
        requestType = (try? container.decode(RequestType.self, forKey: .requestType)) ?? .attention
        timeToStayAlive = (try? container.decode(Int.self, forKey: .timeToStayAlive))
        _id = (try? container.decode(String.self, forKey: ._id)) ?? ""
        time = (try? container.decode(String.self, forKey: .time))
        timeRaw = (try? container.decode(Date.self, forKey: .timeRaw)) ?? Date()
        distance = (try? container.decode(Float.self, forKey: .distance))
        user = (try? container.decode(User.self, forKey: .user))
        answersCount = (try? container.decode(Int.self, forKey: .answersCount)) ?? 0
    }
}

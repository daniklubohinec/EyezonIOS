//
//  Button.swift
//  EyezonBusiness
//
//  Created by  MoreBlood on 7/27/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

enum UserDataType: String, Codable {
    case None = "NONE"
    case Email = "EMAIL"
    case Name = "NAME"
    case Phone = "PHONE"
}

class Button: Codable {
    
    var user: User?
    var name: String = ""
    var askedUserData: UserDataType = .None
    var greetingText: String = ""
    var waitingText: String = ""
    var mainText: String = ""
    var domains: [String] = []
    var workers: [Worker] = []
    var dialogs: [Dialog] = []
    // var business: Business = Business()
    // var metric: Metric = Metric()
    
    init() {}
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        user = try container.decode(User.self, forKey: .user)
        name = try container.decode(String.self, forKey: .name)
        askedUserData = (try? container.decode(UserDataType.self, forKey: .askedUserData)) ?? UserDataType.None
        greetingText = try container.decode(String.self, forKey: .greetingText)
        waitingText = try container.decode(String.self, forKey: .waitingText)
        mainText = try container.decode(String.self, forKey: .mainText)
        domains = (try? container.decode([String].self, forKey: .domains)) ?? []
        workers = (try? container.decode([Worker].self, forKey: .workers)) ?? []
        dialogs = (try? container.decode([Dialog].self, forKey: .dialogs)) ?? []
        // business = try container.decode(Business.self, forKey: .business)
        // metric = try container.decode(Metric.self, forKey: .metric)
    }
}

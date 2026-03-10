//
//  User.swift
//  EyezonBusiness
//
//  Created by  MoreBlood on 7/27/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

enum UserType: String, Codable {
    case Admin = "ADMIN"
    case BusinessOwner = "BUSINESS_OWNER"
    case Streamer = "STREAMER"
}

enum UserState: String, Codable {
    case Away = "AWAY"
    case Active = "ACTIVE"
    case Awaiting = "AWAITING"
}

class User: Codable {
    
    var firstName: String = ""
    var lastName: String = ""
    var fullName: String = ""
    var email: String = ""
    var userId: String = ""
    var _id: String = ""
    var password: String = ""
    var isVerified: Bool = false
    var type: UserType = .Admin
    var state: UserState = .Away
    var fcmTokens: [String] = []
    var tokens: Token?
    var workingHours: WorkingHours?
    var answerTemplates: [TemplateReply]?
    var login: String?
    var localization: String?
    var answerTemplatesEnabled: Bool?
    // var buttons: [Button] = []
    // var business: Business = Business()
    /// Eyezon 2.0 Fields
    var id: Int?
    var role: UserType?
    var internalStreamerId: String?
    
    init() {}
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        firstName = try container.decode(String.self, forKey: .firstName)
        lastName = try container.decode(String.self, forKey: .lastName)
        fullName = firstName + " " + lastName
        _id = try container.decodeIfPresent(String.self, forKey: ._id) ?? ""
        email = try container.decodeIfPresent(String.self, forKey: .email) ?? ""
        login = try container.decodeIfPresent(String.self, forKey: .login) ?? ""
        userId = email
        password = try container.decodeIfPresent(String.self, forKey: .password) ?? ""
        isVerified = try container.decodeIfPresent(Bool.self, forKey: .isVerified) ?? false
        type = (try? container.decodeIfPresent(UserType.self, forKey: .type)) ?? UserType.Admin
        state = (try? container.decode(UserState.self, forKey: .state)) ?? UserState.Away
        fcmTokens = (try? container.decodeIfPresent([String].self, forKey: .fcmTokens)) ?? []
        tokens = try? container.decodeIfPresent(Token.self, forKey: .tokens)
        workingHours = try container.decodeIfPresent(WorkingHours.self, forKey: .workingHours)
        answerTemplates = try container.decodeIfPresent([TemplateReply].self, forKey: .answerTemplates)
        localization = try container.decodeIfPresent(String.self, forKey: .localization)
        answerTemplatesEnabled = try container.decodeIfPresent(Bool.self, forKey: .answerTemplatesEnabled) ?? false
        // buttons = (try? container.decode([Button].self, forKey: .buttons)) ?? []
        // business = try container.decode(Business.self, forKey: .business)
        id = try container.decodeIfPresent(Int.self, forKey: .id)
        role = try container.decodeIfPresent(UserType.self, forKey: .role)
        internalStreamerId = try container.decodeIfPresent(String.self, forKey: .internalStreamerId)
        if let id = id {
            self._id = "\(id)"
            self.type = role!
        }
    }
}

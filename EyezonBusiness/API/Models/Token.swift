//
//  Token.swift
//  EyezonBusiness
//
//  Created by  MoreBlood on 8/6/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

class Token: Codable {
    
    var accessToken: String = ""
    var type: String = ""
    var expiresIn: String = ""
    var refreshToken: String = ""
    
    init() {}
    
    init(
        accessToken: String,
        refreshToken: String
    ) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
    }
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        accessToken = try container.decode(String.self, forKey: .accessToken)
        type = try container.decode(String.self, forKey: .type)
        expiresIn = try container.decode(String.self, forKey: .expiresIn)
        refreshToken = try container.decode(String.self, forKey: .refreshToken)
    }
}

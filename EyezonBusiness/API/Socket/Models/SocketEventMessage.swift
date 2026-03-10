//
//  Message.swift
//  EyezonBusiness
//
//  Created by  MoreBlood on 7/27/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

class SocketEventMessage: Codable {
    var userId: String = ""
    var dialog: String = ""
    var messageText: String = ""
    
    init() {
    }
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        userId = (try? container.decode(String.self, forKey: .userId)) ?? ""
        dialog = (try? container.decode(String.self, forKey: .dialog)) ?? ""
        messageText = (try? container.decode(String.self, forKey: .messageText)) ?? ""
    }
}

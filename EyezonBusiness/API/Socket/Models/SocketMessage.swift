//
//  Message.swift
//  EyezonBusiness
//
//  Created by  MoreBlood on 7/27/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

class SocketMessage: Codable {
    var userId: String = ""
    var dialogId: String = ""
    var messageText: String = ""
    var attachmentType: String?
    var attachmentUrl: String?
    var attachmentThumb: String?
    var highlight: String?
    
    init() {
    }
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        userId = (try? container.decode(String.self, forKey: .userId)) ?? ""
        dialogId = (try? container.decode(String.self, forKey: .dialogId)) ?? ""
        messageText = (try? container.decode(String.self, forKey: .messageText)) ?? ""
        attachmentType = try container.decode(String.self, forKey: .attachmentType)
        attachmentUrl = try container.decode(String.self, forKey: .attachmentUrl)
        attachmentThumb = try container.decode(String.self, forKey: .attachmentThumb)
        highlight = try container.decodeIfPresent(String.self, forKey: .highlight)
    }
}

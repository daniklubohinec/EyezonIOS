//
//  DeleteDialogPayload.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 03.06.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation

class DeleteDialogPayload: Codable {
    
    var userId: String = ""
    var dialogId: String = ""
    
    init(userId: String, dialogId: String) {
        self.userId = userId
        self.dialogId = dialogId
    }
    
    init() { }
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        userId = try container.decode(String.self, forKey: .userId)
        dialogId = (try? container.decode(String.self, forKey: .dialogId)) ?? ""
    }
}

class DeleteMessagePayload: Codable {
    
    var dialogId: String = ""
    var messageId: String = ""
    
    init(dialogId: String, messageId: String) {
        self.dialogId = dialogId
        self.messageId = messageId
    }
    
    init() { }
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        dialogId = try container.decode(String.self, forKey: .dialogId)
        messageId = try container.decode(String.self, forKey: .messageId)
    }
}

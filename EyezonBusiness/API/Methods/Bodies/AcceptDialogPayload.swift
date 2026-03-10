//
//  Dialog.swift
//  EyezonBusiness
//
//  Created by  MoreBlood on 7/27/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

class AcceptDialogPayload: Codable {
    
    var userId: String = ""
    var dialogId: String = ""
    
    init(userId: String, dialogId: String) {
        self.userId = userId
        self.dialogId = dialogId
    }
    
    init() {
    }
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        userId = try container.decode(String.self, forKey: .userId)
        dialogId = (try? container.decode(String.self, forKey: .dialogId)) ?? ""
    }
}

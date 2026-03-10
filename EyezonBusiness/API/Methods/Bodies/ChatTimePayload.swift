//
//  ChatTimePayload.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 03.11.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import Foundation

class ChatTimePayload: Codable {
    var dialogId: String
    var timeMs: Int
    
    init(
        dialogId: String,
        timeMs: Int
    ) {
        self.dialogId = dialogId
        self.timeMs = timeMs
    }
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        dialogId = try container.decode(String.self, forKey: .dialogId)
        timeMs = (try? container.decode(Int.self, forKey: .timeMs)) ?? 0
    }
}

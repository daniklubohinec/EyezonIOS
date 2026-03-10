//
//  ReturnRequestPayload.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 19.02.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import Foundation

class ReturnRequestPayload: Codable {
    var dialogId: String
    var requestReturnedText: String
    
    init(dialogId: String, requestReturnedText: String) {
        self.dialogId = dialogId
        self.requestReturnedText = requestReturnedText
    }
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        dialogId = try container.decode(String.self, forKey: .dialogId)
        requestReturnedText = try container.decodeIfPresent(String.self, forKey: .requestReturnedText) ?? ""
    }
}

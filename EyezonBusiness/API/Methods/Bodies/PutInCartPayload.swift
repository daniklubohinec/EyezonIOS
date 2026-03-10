//
//  PutInCartPayload.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 19.11.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation

class PutInCartPayload: Codable {
    var dialogId: String
    var putInCart: String
    var barcode: String?
    var sku: String?
    
    init(dialogId: String, putInCart: String, barcode: String?) {
        self.dialogId = dialogId
        self.putInCart = putInCart
        self.barcode = barcode
    }
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        dialogId = try container.decode(String.self, forKey: .dialogId)
        putInCart = try container.decodeIfPresent(String.self, forKey: .putInCart) ?? ""
        barcode = try container.decodeIfPresent(String.self, forKey: .barcode)
        sku = try container.decodeIfPresent(String.self, forKey: .sku)
    }
}

class NewPutInCartPayload: Codable {
    var streamId: Int?
    var putInCartStatus: String?
    var sku: String?
    var sessionId: Int?
}

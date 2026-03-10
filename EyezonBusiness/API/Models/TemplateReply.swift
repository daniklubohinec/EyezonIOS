//
//  TemplateReply.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 20.07.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation

struct TemplateReply: Codable {
    var id: String? = ""
    var order: Int
    var value: String
    
    private enum CodingKeys: String, CodingKey {
        case id = "_id"
        case order
        case value
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(order, forKey: .order)
        try container.encode(value, forKey: .value)
    }
}

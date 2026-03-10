//
//  PlanType.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 28/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

class PlanType: Codable {
    
    var name: String = ""
    var description: String = ""
    var price: Price = Price()
    var smart: Bool = false
    var web: Bool = false
    var sessions: Int = 0
    var isCustom: Bool = false
    var position: Int = 0
    
    init() {}
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        name = try container.decode(String.self, forKey: .name)
        description = try container.decode(String.self, forKey: .description)
        price = try container.decode(Price.self, forKey: .price)
        smart = try container.decode(Bool.self, forKey: .smart)
        web = try container.decode(Bool.self, forKey: .web)
        sessions = try container.decode(Int.self, forKey: .sessions)
        isCustom = try container.decode(Bool.self, forKey: .isCustom)
        position = try container.decode(Int.self, forKey: .position)
    }
}

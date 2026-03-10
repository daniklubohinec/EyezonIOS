//
//  Price.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 28/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

class Price: Codable {
    
    var currency: String = ""
    var amount: Int = 0
    var afterLimit: Int = 0
    
    init() {}
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        currency = try container.decode(String.self, forKey: .currency)
        amount = try container.decode(Int.self, forKey: .amount)
        afterLimit = try container.decode(Int.self, forKey: .afterLimit)
    }
}

//
//  Metric.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 28/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

class Metric: Codable {
    
    // var button: Button = Button()
    var subscription: Subscription?
    var statistics: [Statistic] = []
    
    init() {}
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        // button = try container.decode(Button.self, forKey: .button)
        subscription = try container.decode(Subscription.self, forKey: .subscription)
        statistics = (try? container.decode([Statistic].self, forKey: .statistics)) ?? []
    }
}

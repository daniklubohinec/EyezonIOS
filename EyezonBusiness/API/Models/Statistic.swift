//
//  Statistics.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 28/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

enum StatisticType: String, Codable {
    case Click = "CLICK"
    case Request = "SENDED_REQUESTS"
    case Stream = "STREAMS_COUNT"
}

class Statistic: Codable {
    
    var metric: Metric = Metric()
    var type: StatisticType = .Click
    var count: Int = 0
    
    init() {}
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        metric = try container.decode(Metric.self, forKey: .metric)
        type = (try? container.decode(StatisticType.self, forKey: .type)) ?? StatisticType.Click
        count = try container.decode(Int.self, forKey: .count)
    }
}

//
//  Subscription.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 28/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

enum SubscriptionStatus: String, Codable {
    case Active = "ACTIVE"
    case Pending = "PENDING"
    case Expired = "EXPIRED"
}

class Subscription: Codable {
    
    var business: Business = Business()
    var startDate: Date = Date()
    var endDate: Date = Date()
    var plan: PlanType = PlanType()
    var status: SubscriptionStatus = .Active
    var metric: Metric = Metric()
    
    init() {}
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        business = try container.decode(Business.self, forKey: .business)
        startDate = try container.decode(Date.self, forKey: .startDate)
        endDate = try container.decode(Date.self, forKey: .endDate)
        plan = try container.decode(PlanType.self, forKey: .plan)
        status = (try? container.decode(SubscriptionStatus.self, forKey: .status)) ?? SubscriptionStatus.Active
        metric = try container.decode(Metric.self, forKey: .metric)
    }
}

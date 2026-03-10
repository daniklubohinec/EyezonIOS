//
//  WorkingHours.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 25.06.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation

final class WorkingHours: Codable {
    var sunday: WorkingItem?
    var saturday: WorkingItem?
    var weekdays: WorkingItem?
    var timeZone: String = ""
    
    init() {}
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        sunday = try container.decodeIfPresent(WorkingItem.self, forKey: .sunday)
        saturday = try container.decodeIfPresent(WorkingItem.self, forKey: .saturday)
        weekdays = try container.decodeIfPresent(WorkingItem.self, forKey: .weekdays)
        timeZone = try container.decodeIfPresent(String.self, forKey: .timeZone) ?? ""
    }
}

final class WorkingItem: Codable {
    var from: String?
    var to: String?
    
    private enum CodingKeys: String, CodingKey {
        case from
        case to
    }
    
    init(from: String?, to: String?) {
        self.from = from
        self.to = to
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        from = try container.decodeIfPresent(String.self, forKey: .from)
        to = try container.decodeIfPresent(String.self, forKey: .to)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        if from != nil {
            try container.encode(from, forKey: .from)
        } else {
            try container.encodeNil(forKey: .from)
        }
        if to != nil {
            try container.encode(to, forKey: .to)
        } else {
            try container.encodeNil(forKey: .to)
        }
    }
}

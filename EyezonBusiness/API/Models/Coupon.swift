//
//  Coupon.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 26/01/2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation

class Coupon: Codable {
    var _id: String = ""
    var updatedAt: String = ""
    var createdAt: String = ""
    var name: String = ""
    var description: String = ""
    var price: Int = 0
    var business: String = ""
    var color: String = ""
    
    init() { }
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        _id = try container.decode(String.self, forKey: ._id)
        updatedAt = (try? container.decode(String.self, forKey: .updatedAt)) ?? ""
        createdAt = (try? container.decode(String.self, forKey: .createdAt)) ?? ""
        name = (try? container.decode(String.self, forKey: .name)) ?? ""
        description = (try? container.decode(String.self, forKey: .description)) ?? ""
        price = (try? container.decode(Int.self, forKey: .price)) ?? 0
        business = (try? container.decode(String.self, forKey: .business)) ?? ""
        color = (try? container.decode(String.self, forKey: .color)) ?? ""
    }
}

extension Coupon: Hashable {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(_id)
        hasher.combine(updatedAt)
        hasher.combine(createdAt)
        hasher.combine(name)
        hasher.combine(description)
        hasher.combine(price)
        hasher.combine(business)
        hasher.combine(color)
    }
    
    public static func == (lhs: Coupon, rhs: Coupon) -> Bool {
        if lhs === rhs {
            return true
        }
        if type(of: lhs) != type(of: rhs) {
            return false
        }
        if lhs._id != rhs._id {
            return false
        }
        if lhs.updatedAt != rhs.updatedAt {
            return false
        }
        if lhs.createdAt != rhs.createdAt {
            return false
        }
        if lhs.name != rhs.name {
            return false
        }
        if lhs.description != rhs.description {
            return false
        }
        if lhs.price != rhs.price {
            return false
        }
        if lhs.business != rhs.business {
            return false
        }
        if lhs.color != rhs.color {
            return false
        }
        return true
    }
}

extension Coupon {
    func updatedAtAsDate() -> Date {
        let isoDate = self.updatedAt
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ"
        var localeId = dateFormatter.locale.identifier
        if !localeId.hasSuffix("_POSIX") {
            localeId = localeId.appending("_POSIX")
            dateFormatter.locale = Locale(identifier: localeId)
        }
        return dateFormatter.date(from: isoDate) ?? Date()
    }
    
    func createdAtAsDate() -> Date {
        let isoDate = self.createdAt
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ"
        var localeId = dateFormatter.locale.identifier
        if !localeId.hasSuffix("_POSIX") {
            localeId = localeId.appending("_POSIX")
            dateFormatter.locale = Locale(identifier: localeId)
        }
        return dateFormatter.date(from: isoDate) ?? Date()
    }
}

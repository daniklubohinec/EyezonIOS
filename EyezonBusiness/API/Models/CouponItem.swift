//
//  CouponItem.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 26/01/2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation

enum CouponStatus: String, Codable, Hashable {
    case pending = "PENDING"
    case ready = "READY"
}

final class CouponItem: Codable {
    var _id = ""
    var coupon: Coupon?
    var status: CouponStatus = .pending
    
    init() { }
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        _id = try container.decode(String.self, forKey: ._id)
        coupon = try? container.decode(Coupon.self, forKey: .coupon)
        status = (try? container.decode(CouponStatus.self, forKey: .status)) ?? .pending
    }
}

extension CouponItem: Hashable {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(_id)
        hasher.combine(coupon)
        hasher.combine(status)
    }
    
    public static func == (lhs: CouponItem, rhs: CouponItem) -> Bool {
        if lhs === rhs {
            return true
        }
        if type(of: lhs) != type(of: rhs) {
            return false
        }
        if lhs._id != rhs._id {
            return false
        }
        if lhs.coupon != rhs.coupon {
            return false
        }
        if lhs.status != rhs.status {
            return false
        }
        return true
    }
}

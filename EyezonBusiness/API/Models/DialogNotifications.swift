//
//  DialogNotifications.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 18.05.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation

final class DialogNotifications: Codable {
    var push: Bool
    var email: Bool
    var sms: Bool
}

extension DialogNotifications: Equatable, Hashable {
    func hash(into hasher: inout Hasher) {
        hasher.combine(push)
        hasher.combine(email)
        hasher.combine(sms)
    }
    
    static func == (lhs: DialogNotifications, rhs: DialogNotifications) -> Bool {
        return lhs.push != rhs.push && lhs.email != rhs.email && lhs.sms != rhs.sms
    }
}

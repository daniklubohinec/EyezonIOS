//
//  CouponsCellModel.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 19/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation
import RxDataSources

struct CouponsCellModel {
    var coupon: CouponItem
}

extension CouponsCellModel: IdentifiableType, Equatable {
    typealias Identity = CouponItem
    
    var identity: Identity {
        self.coupon
    }
    
    static func == (lhs: CouponsCellModel, rhs: CouponsCellModel) -> Bool {
        lhs.coupon._id == rhs.coupon._id
    }
}

struct CouponsSection {
    var header: String
    var items: [Item]
}

extension CouponsSection: AnimatableSectionModelType {
    typealias Item = CouponsCellModel
    
    var identity: String {
        header
    }
    
    init(original: CouponsSection, items: [Item]) {
        self = original
        self.items = items
    }
}

enum CouponConstants {
    static let containerRadius: CGFloat = 8
    static let borderWidth: CGFloat = 1
    static let borderColor: CGColor = R.color.cEBEBF5o60()?.cgColor ?? UIColor.white.withAlphaComponent(0.6).cgColor
    static let borderRadius: CGFloat = 14
}

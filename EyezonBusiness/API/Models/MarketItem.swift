//
//  MarketItem.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 13/02/2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation

final class MarketItem: Coupon {
}

extension MarketItem {
    func toStoreCellModel() -> StoreCellModel {
        return StoreCellModel(item: self)
    }
}

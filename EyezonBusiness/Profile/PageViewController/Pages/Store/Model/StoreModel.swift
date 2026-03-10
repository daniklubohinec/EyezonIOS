//
//  StoreModel.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 19/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation
import RxDataSources

struct StoreCellModel {
    var item: MarketItem
}

extension StoreCellModel: IdentifiableType, Equatable {
    typealias Identity = MarketItem
    
    var identity: Identity {
        self.item
    }
    
    static func == (lhs: StoreCellModel, rhs: StoreCellModel) -> Bool {
        lhs.item._id == rhs.item._id
    }
}

struct StoreSection {
    var header: String
    var items: [Item]
}

extension StoreSection: AnimatableSectionModelType {
    typealias Item = StoreCellModel
    
    var identity: String {
        header
    }
    
    init(original: StoreSection, items: [Item]) {
        self = original
        self.items = items
    }
}

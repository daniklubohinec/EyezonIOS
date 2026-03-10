//
//  HistoryModel.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 19/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation
import RxDataSources

enum HistoryCellModel {
    case incomingTransaction(Transaction)
    case outcomingTransaction(Transaction)
    
    var transaction: Transaction {
        switch self {
        case .incomingTransaction(let transaction):
            return transaction
        case .outcomingTransaction(let transaction):
            return transaction
        }
    }
}

extension HistoryCellModel: IdentifiableType, Equatable {
    typealias Identity = Transaction
    
    var identity: Identity {
        self.transaction
    }
    
    static func == (lhs: HistoryCellModel, rhs: HistoryCellModel) -> Bool {
        lhs.transaction._id == rhs.transaction._id
    }
}

struct HistorySection {
    var header: String
    var items: [Item]
}

extension HistorySection: AnimatableSectionModelType {
    typealias Item = HistoryCellModel
    
    var identity: String {
        header
    }
    
    init(original: HistorySection, items: [Item]) {
        self = original
        self.items = items
    }
}

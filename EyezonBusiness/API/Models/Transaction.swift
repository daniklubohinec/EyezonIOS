//
//  Transaction.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 20/01/2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation

enum TransactionStatusType: String, Codable, Hashable {
    case rejected = "REJECTED"
    case done = "DONE"
}

enum TransactionType: String, Codable, Hashable {
    case incoming = "INCOMING"
    case outcoming = "OUTCOMING"
}

enum TransactionTargetType: String, Codable, Hashable {
    case coupon = "COUPON"
    case stream = "STREAM"
}

final class Transaction: Codable {
    var _id: String = ""
    var updatedAt: String = ""
    var createdAt: String = ""
    var status: TransactionStatusType = .rejected
    var transactionType: TransactionType = .outcoming
    var targetType: TransactionTargetType = .coupon
    var wallet: String = ""
    var amount: Int = 0
    
    init() { }
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        _id = try container.decode(String.self, forKey: ._id)
        updatedAt = (try? container.decode(String.self, forKey: .updatedAt)) ?? ""
        createdAt = (try? container.decode(String.self, forKey: .createdAt)) ?? ""
        status = (try? container.decode(TransactionStatusType.self, forKey: .status)) ?? .rejected
        transactionType = (try? container.decode(TransactionType.self, forKey: .transactionType)) ?? .outcoming
        targetType = (try? container.decode(TransactionTargetType.self, forKey: .targetType)) ?? .coupon
        wallet = (try? container.decode(String.self, forKey: .wallet)) ?? ""
        amount = (try? container.decode(Int.self, forKey: .amount)) ?? 0
    }
    
    enum CodingKeys: String, CodingKey {
        case _id
        case updatedAt
        case createdAt
        case status
        case transactionType = "type"
        case targetType
        case wallet
        case amount
    }
}

extension Transaction: Hashable {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(_id)
        hasher.combine(updatedAt)
        hasher.combine(createdAt)
        hasher.combine(status)
        hasher.combine(transactionType)
        hasher.combine(targetType)
        hasher.combine(wallet)
        hasher.combine(amount)
    }
    
    public static func == (lhs: Transaction, rhs: Transaction) -> Bool {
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
        if lhs.status != rhs.status {
            return false
        }
        if lhs.transactionType != rhs.transactionType {
            return false
        }
        if lhs.targetType != rhs.targetType {
            return false
        }
        if lhs.wallet != rhs.wallet {
            return false
        }
        if lhs.amount != rhs.amount {
            return false
        }
        return true
    }
}

extension Transaction {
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
    
    func getAmountString() -> String {
        if status == .rejected {
            return "rejected".localizedFromJSON
        }
        if amount == 0 {
            return "accepted".localizedFromJSON
        }
        return transactionType == .incoming ? "+\(amount)" : "-\(amount)"
    }
}

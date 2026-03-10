//
//  TransactionsBody.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 20/01/2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation

struct TransactionsBody: Codable {
    var transactions: [Transaction]
}

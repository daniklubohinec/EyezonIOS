//
//  API-Error.swift
//  EyezonBusiness
//
//  Created by  MoreBlood on 7/27/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation
enum API: Error {
    case Error(code: String, type: String, message: String)
    case Token(message: String)
}

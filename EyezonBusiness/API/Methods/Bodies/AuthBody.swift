//
//  AuthBody.swift
//  EyezonBusiness
//
//  Created by  MoreBlood on 8/6/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

struct AuthBody: Codable {
    let email: String
    let password: String
    let apnToken: String
}

//
//  LoginResponse.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 19.08.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation

struct LoginResponse: Codable {
    let userId: Int
    let accessToken: String
    let refreshToken: String
}

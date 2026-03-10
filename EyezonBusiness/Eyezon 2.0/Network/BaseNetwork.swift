//
//  BaseNetwork.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 19.08.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation
import Alamofire

class BaseNetwork {
    var headers: HTTPHeaders {
        var headers: HTTPHeaders = [:]
        if let token = UserStore.shared.newApiToken {
            headers = ["authorization": "Bearer \(token.accessToken)"]
        }
        return headers
    }
}

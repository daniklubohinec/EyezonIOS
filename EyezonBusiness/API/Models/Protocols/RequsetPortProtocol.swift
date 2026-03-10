//
//  RequestProtocol.swift
//  EyezonBusiness
//
//  Created by  MoreBlood on 7/28/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

protocol RequsetPortProtocol: AnyObject {
    var _id: String { get }
    var user: User? { get }
    var userId: String { get }
}

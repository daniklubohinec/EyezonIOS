//
//  DeleteDialogsPayload.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 24.11.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import Foundation

struct DeleteDialogsPayload: Codable {
    let dialogIds: [String]
}

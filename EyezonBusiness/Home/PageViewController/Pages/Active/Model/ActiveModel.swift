//
//  ActiveModel.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 17.05.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation

enum ActiveEvent {
    case select(Int?, Int)
    case delete
}

enum ActiveState {
    case initial
    case selecting
}

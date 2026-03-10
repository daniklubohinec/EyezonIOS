//
//  URL.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 10.07.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation

extension URL {
    var isValid: Bool {
        return UIApplication.shared.canOpenURL(self)
    }
}

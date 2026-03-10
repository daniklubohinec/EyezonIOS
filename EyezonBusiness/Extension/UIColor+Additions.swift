//
//  UIColor+Additions.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 22.09.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation

enum UserInGroupColors {
    static let colors = [R.color.cFF2D55()!,
                         R.color.c0045D9()!,
                         R.color.c029C6D()!,
                         R.color.cFFBF0D()!,
                         R.color.cD93300()!,
                         R.color.c096DD9()!,
                         R.color.c5FB048()!,
                         R.color.c6900D9()!,
                         R.color.cD977B0()!]
}

extension UIColor {
    /// - Parameter hex: A hex string, can either contain # or not
    convenience init(hex string: String) {
        var hex = string.hasPrefix("#")
            ? String(string.dropFirst())
            : string
        guard hex.count == 3 || hex.count == 6
        else {
            self.init(white: 1.0, alpha: 0.0)
            return
        }
        if hex.count == 3 {
            for (index, char) in hex.enumerated() {
                hex.insert(char, at: hex.index(hex.startIndex, offsetBy: index * 2))
            }
        }
        
        self.init(
            red: CGFloat((Int(hex, radix: 16)! >> 16) & 0xFF) / 255.0,
            green: CGFloat((Int(hex, radix: 16)! >> 8) & 0xFF) / 255.0,
            blue: CGFloat((Int(hex, radix: 16)!) & 0xFF) / 255.0, alpha: 1.0)
    }
}

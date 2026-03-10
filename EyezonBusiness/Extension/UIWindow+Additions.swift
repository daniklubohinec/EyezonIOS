//
//  UIWindow+Additions.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 22.12.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation
import UIKit

extension UIWindow {
    func topViewController() -> UIViewController? {
        var top = self.rootViewController
        while true {
            if let presented = top?.presentedViewController {
                top = presented
            } else if let nav = top as? UINavigationController {
                top = nav.visibleViewController
            } else if let tab = top as? UITabBarController {
                top = tab.selectedViewController
            } else {
                break
            }
        }
        return top
    }
}

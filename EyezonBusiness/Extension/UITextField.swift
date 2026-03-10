//
//  UITextField.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 22/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit

extension UITextField {
    // TextField bottom border
    func setBottomBorder() {
        self.borderStyle = .none
        self.layer.masksToBounds = false
        self.layer.shadowColor = R.color.c656565()?.cgColor
        self.layer.shadowOffset = CGSize(width: 0.0, height: 1.0)
        self.layer.shadowOpacity = 1.0
        self.layer.shadowRadius = 0.0
    }
}

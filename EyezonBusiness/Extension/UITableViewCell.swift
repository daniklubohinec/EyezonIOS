//
//  UITableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 19/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

@IBDesignable extension UITableViewCell {
    // Change tableViewCell selected color
    @IBInspectable var selectedColor: UIColor? {
        get {
            return selectedBackgroundView?.backgroundColor
        } set {
            if let color = newValue {
                selectedBackgroundView = UIView()
                selectedBackgroundView!.backgroundColor = color
            } else {
                selectedBackgroundView = nil
            }
        }
    }
}

extension UITableViewCell {
    func requestTimeAgo(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInYesterday(date) {
            return "yesterday".localizedFromJSON
        } else {
            return date.timeAgo()
        }
    }
}

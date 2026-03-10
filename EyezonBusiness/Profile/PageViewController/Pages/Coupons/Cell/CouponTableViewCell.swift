//
//  CouponTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 03/08/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit

class CouponTableViewCell: UITableViewCell {
    
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var subtitleLabel: UILabel!
    @IBOutlet weak var countLabel: UILabel!
    
    @IBOutlet weak var inProgressView: UIView!
    @IBOutlet weak var inProgressImage: UIButton!
    @IBOutlet weak var inProgressLabel: UILabel!
    
    @IBOutlet weak var borderView: UIView!
    var couponItem: CouponItem!
    
    override func layoutSubviews() {
        super.layoutSubviews()
        containerView.round(corners: .allCorners, radius: CouponConstants.containerRadius)
        borderView.layer.cornerRadius = CouponConstants.borderRadius
        borderView.layer.borderWidth = CouponConstants.borderWidth
        borderView.layer.borderColor = CouponConstants.borderColor
    }
    
    func configure(couponItem: CouponItem) {
        guard let coupon = couponItem.coupon else {
            return
        }
        self.couponItem = couponItem
        
        let couponColor = UIColor(hex: coupon.color)
        
        containerView.backgroundColor = couponColor
        titleLabel.text = coupon.name
        subtitleLabel.text = coupon.description
        countLabel.text = "\(coupon.price)"
        switch couponItem.status {
        case .pending:
            inProgressLabel.textColor = couponColor
            inProgressImage.tintColor = couponColor
            inProgressView.isHidden = false
            subtitleLabel.isHidden = true
            inProgressLabel.text = "awaitingConfirmation".localizedFromJSON
        case .ready:
            inProgressView.isHidden = true
            subtitleLabel.isHidden = false
        }
    }
    
    override func prepareForReuse() {
        titleLabel.text = nil
        subtitleLabel.text = nil
        countLabel.text = nil
        inProgressLabel.text = nil
    }
}

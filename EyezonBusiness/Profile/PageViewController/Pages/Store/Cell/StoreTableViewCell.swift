//
//  StoreTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 03/08/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit

class StoreTableViewCell: UITableViewCell {
    
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var subtitleLabel: UILabel!
    @IBOutlet weak var countLabel: UILabel!
    @IBOutlet weak var borderView: UIView!
    var marketItem: MarketItem?
    
    override func layoutSubviews() {
        super.layoutSubviews()
        containerView.round(corners: .allCorners, radius: CouponConstants.containerRadius)
        borderView.layer.cornerRadius = CouponConstants.borderRadius
        borderView.layer.borderWidth = CouponConstants.borderWidth
        borderView.layer.borderColor = CouponConstants.borderColor
    }
    
    func configure(marketItem: MarketItem) {
        self.marketItem = marketItem
        let couponColor = UIColor(hex: marketItem.color)
        
        containerView.backgroundColor = couponColor
        titleLabel.text = marketItem.name
        subtitleLabel.text = marketItem.description
        countLabel.text = "\(marketItem.price)"
    }
    
    override func prepareForReuse() {
        titleLabel.text = nil
        subtitleLabel.text = nil
        countLabel.text = nil
    }
}

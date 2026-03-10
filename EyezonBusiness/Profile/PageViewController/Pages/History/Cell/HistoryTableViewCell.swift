//
//  HistoryTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 19/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

class HistoryTableViewCell: UITableViewCell {
    
    @IBOutlet weak var contentTypeImage: UIImageView!
    @IBOutlet weak var contentTypeLabel: UILabel!
    @IBOutlet weak var repointCountLabel: UILabel!
    @IBOutlet weak var descriptionLabel: UILabel!
    @IBOutlet weak var timeLabel: UILabel!
    
    override func layoutSubviews() {
        super.layoutSubviews()
        
    }
    
    func configure(transaction: Transaction) {
        
        let isOutcomingOrReject  = transaction.transactionType == .outcoming || transaction.status == .rejected
        repointCountLabel.textColor =  isOutcomingOrReject ? R.color.cFF4500() : R.color.c7FD562()
        repointCountLabel.text = transaction.getAmountString()
        
        let historyFormatter = DateFormatter()
        historyFormatter.dateFormat = "historyFormatter".localizedFromJSON
        timeLabel.text = historyFormatter.string(from: transaction.updatedAtAsDate())
        
        switch transaction.targetType {
        case .coupon:
            if transaction.getAmountString() == "accepted".localizedFromJSON {
                contentTypeImage.image = R.image.whiteCircleCheckmark()
                contentTypeLabel.text = "request".localizedFromJSON
                descriptionLabel.text = "couponAccepted".localizedFromJSON
            } else if transaction.getAmountString() == "rejected".localizedFromJSON {
                contentTypeImage.image = R.image.whiteCircleCross()
                contentTypeLabel.text = "request".localizedFromJSON
                descriptionLabel.text = "couponDenied".localizedFromJSON
            } else {
                contentTypeImage.image = R.image.whiteCoupon()
                contentTypeLabel.text = "coupon".localizedFromJSON
                descriptionLabel.text = "purchasedCoupon".localizedFromJSON
            }
        case .stream:
            contentTypeImage.image = R.image.whiteStream()
            descriptionLabel.text = "endedStream".localizedFromJSON
            contentTypeLabel.text = "liveStream".localizedFromJSON
        }
    }
    
    override func prepareForReuse() {
        contentTypeImage.image = nil
        contentTypeLabel.text = nil
        repointCountLabel.text = nil
        descriptionLabel.text = nil
        timeLabel.text = nil
    }
}

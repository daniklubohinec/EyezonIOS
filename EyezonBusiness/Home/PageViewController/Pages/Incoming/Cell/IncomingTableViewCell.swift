//
//  IncomingTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 17.05.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit
import RxSwift

class IncomingTableViewCell: UITableViewCell {
    
    @IBOutlet weak var backView: UIView!
    
    @IBOutlet weak var onlineBackView: UIView!
    
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var descriptionLabel: UILabel!
    @IBOutlet weak var timeLabel: UILabel!
    @IBOutlet weak var inChatLabel: UILabel!
    @IBOutlet weak var inChatImageView: UIImageView!
    
    @IBOutlet weak var timeIsUpLabel: UILabel!
    
    @IBOutlet weak var returnRequestBackView: UIView!
    @IBOutlet weak var returnRequestTitleLabel: UILabel!
    
    @IBOutlet weak var returnRequestHeightConstraint: NSLayoutConstraint!
    @IBOutlet weak var returnRequestBottomConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var pageButton: UIButton!
    
    @IBOutlet weak var pushNotificationImage: UIImageView!
    
    var dialog: Dialog!
    var disposeBag = DisposeBag()
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        
        inChatImageView.reloadInputViews()
        inChatImageView.setNeedsDisplay()
    }
    
    func configure(dialog: Dialog) {
        self.dialog = dialog
        
        pageButton.setTitle("productDetails".localizedFromJSON, for: .normal)
        
        if WidgetVersionManager.shared.isNewWidget,
           let participant = dialog.sessionParticipants?.filter({ $0.type != .STREAMER }).first {
            guard let state = participant.state else { return }
            switch state {
            case .closed:
                onlineBackView.isHidden = true
                inChatLabel.text = ""
            case .minimized:
                onlineBackView.isHidden = false
                inChatLabel.text = "minimizedIncoming".localizedFromJSON
                inChatImageView.image = R.image.pinkMinimized()
            case .opened:
                onlineBackView.isHidden = false
                inChatLabel.text = "isClientOnlineIncoming".localizedFromJSON
                inChatImageView.image = R.image.pinkEye()
            }
        } else {
            inChatLabel.text = "inChat".localizedFromJSON
            onlineBackView.isHidden = !dialog.isClientOnline
        }
        
        timeLabel.text = requestTimeAgo(dialog.createdAtAsDate())
        
        titleLabel.text = dialog.title
        descriptionLabel.text = dialog.description
        
        // show pass reqeust text view
        if dialog.requestReturned == true {
            timeIsUpLabel.text = "passRequestReturns".localizedFromJSON.uppercased()
            timeIsUpLabel.isHidden = false
            returnRequestHeightConstraint.constant = 300
            returnRequestBottomConstraint.constant = 16
            returnRequestTitleLabel.text = dialog.requestReturnedText
        } else {
            timeIsUpLabel.text = "timeIsUp".localizedFromJSON
            timeIsUpLabel.isHidden = WidgetVersionManager.shared.isNewWidget ? true : dialog.timerHasGone == false
            returnRequestHeightConstraint.constant = 0
            returnRequestBottomConstraint.constant = 0
            returnRequestTitleLabel.text = nil
        }
        
        if let notifications = dialog.notifications {
            pushNotificationImage.isHidden = !notifications.push
            pushNotificationImage.isHidden = !notifications.email
            pushNotificationImage.isHidden = !notifications.sms
        } else {
            if WidgetVersionManager.shared.isNewWidget {
                let needShowIcon = dialog.vkNotifications || dialog.emailNotifications
                pushNotificationImage.isHidden = !needShowIcon
            } else {
                pushNotificationImage.isHidden = true
            }
        }
    }
    
    override func prepareForReuse() {
        titleLabel.text = nil
        descriptionLabel.text = nil
        timeLabel.text = nil
    }
}

//
//  ActiveTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 17.05.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit
import RxSwift

class ActiveTableViewCell: UITableViewCell {
    
    @IBOutlet weak var backView: UIView!
    @IBOutlet weak var onlineBackView: UIView!
    
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var descriptionLabel: UILabel!
    @IBOutlet weak var unreadCountLabel: UILabel!
    @IBOutlet weak var timeLabel: UILabel!
    @IBOutlet weak var inChatLabel: UILabel!
    @IBOutlet weak var inChatImageView: UIImageView!
    
    @IBOutlet weak var appointmentBackView: UIView!
    @IBOutlet weak var appointmentTitleLabel: UILabel!
    
    @IBOutlet weak var appointmentBackViewHeightConstraint: NSLayoutConstraint!
    @IBOutlet weak var appointmentBackViewBottomConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var pageButton: UIButton!
    @IBOutlet weak var moreButton: UIButton!
    
    @IBOutlet weak var pushNotificationImage: UIImageView!
    
    @IBOutlet weak var unreadCountLeadingConstraint: NSLayoutConstraint!
    @IBOutlet weak var unreadCountWidthConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var selectedView: UIView!
    @IBOutlet weak var selectedLabel: UILabel!
    
    var select: (() -> Void)?
    
    var dialog: Dialog!
    var disposeBag = DisposeBag()
    private var selectedCell: Bool = false
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        
        inChatImageView.reloadInputViews()
        inChatImageView.setNeedsDisplay()
    }
    
    func configure(dialog: Dialog, isSelected: Bool) {
        self.dialog = dialog
        self.selectedCell = isSelected
        
        selectedView.isHidden = !isSelected
        
        backView.backgroundColor = isSelected ? R.color.c48484A() : R.color.c333333()
        
        selectedLabel.text = "selected".localizedFromJSON.uppercased()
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
        
        if dialog.unreadCount > 0 || dialog.newMessages > 0 {
            unreadCountLabel.isHidden = false
            unreadCountLabel.text = WidgetVersionManager.shared.isNewWidget ? "\(dialog.newMessages)" : "\(dialog.unreadCount)"
            unreadCountLeadingConstraint.constant = 4
            unreadCountWidthConstraint.constant = 16
        } else {
            unreadCountLabel.isHidden = true
            unreadCountLabel.text = ""
            unreadCountLeadingConstraint.constant = 0
            unreadCountWidthConstraint.constant = 0
        }
        
        timeLabel.text = requestTimeAgo(dialog.updatedAtAsDate())
        titleLabel.text = dialog.title
        descriptionLabel.text = dialog.description
        
        if let status = dialog.appointmentStatus, dialog.canAppoint == true {
            if status == .accepted || status == .expired {
                appointmentBackView.isHidden = false
                appointmentBackViewHeightConstraint.constant = 300
                appointmentBackViewBottomConstraint.constant = 16
                appointmentBackView.backgroundColor = status == .accepted ? R.color.cFF2D55() : R.color.c4F4F4F()
                appointmentTitleLabel.text = dialog.appointmentString()
            } else {
                appointmentBackView.isHidden = true
                appointmentBackViewHeightConstraint.constant = 0
                appointmentBackViewBottomConstraint.constant = 0
            }
        } else {
            appointmentBackView.isHidden = true
            appointmentBackViewHeightConstraint.constant = 0
            appointmentBackViewBottomConstraint.constant = 0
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
        unreadCountLabel.text = nil
        timeLabel.text = nil
    }
}

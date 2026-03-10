//
//  IncomingTextTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 04/10/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import ActiveLabel

protocol Deletable: AnyObject {
    var message: Message! { get set }
}

class InTextTableViewCell: UITableViewCell, Deletable {
    
    @IBOutlet weak var backView: UIView!
    
    @IBOutlet weak var dashedView: DashedView!
    @IBOutlet weak var titleLabel: ActiveLabel! {
        didSet {
            titleLabel.enabledTypes = [.url]
            titleLabel.URLColor = .white
            titleLabel.URLSelectedColor = .lightGray
        }
    }
    
    @IBOutlet weak var timeLabel: UILabel!
    
    @IBOutlet weak var defaultIconImageView: UIImageView!
    
    @IBOutlet weak var iconWhiteSubstrateView: UIView!
    @IBOutlet weak var iconBackView: UIView!
    @IBOutlet weak var iconLetterLabel: UILabel!
    
    var message: Message! {
        didSet {
            setupView()
        }
    }
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        // Configure the view for the selected state
    }
    
    func configure(user: UserInGroup) {
        let color = user.isOwner ? user.ownerColor : user.color
        
        if user.isOwner {
            timeLabel.text = message.createdAtAsDate().timeHourMinutes() + " " + user.name + " (\("userOwner".localizedFromJSON))"
        } else {
            timeLabel.text = message.createdAtAsDate().timeHourMinutes() + " " + user.name
        }
        
        if let letter = user.name.first {
            defaultIconImageView.isHidden = true
            iconWhiteSubstrateView.isHidden = false
            iconLetterLabel.text = "\(letter)".uppercased()
            iconLetterLabel.textColor = color
            iconBackView.backgroundColor = color?.withAlphaComponent(0.2)
        }
    }
    
    private func setupView() {
        titleLabel.text = message.messageText
        timeLabel.text = message.createdAtAsDate().timeHourMinutes()
        setupMessageHighlight()
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        backView.clipsToBounds = true
        backView.layer.cornerRadius = 10
        backView.layer.maskedCorners = [.layerMaxXMinYCorner, .layerMaxXMaxYCorner, .layerMinXMinYCorner]
    }
    
    func setupMessageHighlight() {
        switch message.highlight {
        case .success:
            backView.backgroundColor = R.color.c0BC286()
            dashedView.isHidden = true
            // custom message text for localization
            titleLabel.text = "addToBasketRequestAccepted".localizedFromJSON
        case .fail:
            backView.backgroundColor = R.color.cFF4500()
            dashedView.isHidden = true
            // custom message text for localization
            titleLabel.text = "addToBasketRequestDeclined".localizedFromJSON
        case .streamerRequest:
            backView.backgroundColor = .clear
            dashedView.isHidden = false
        case .personalDataAccepted, .personalDataAcceptedWithoutInfo:
            backView.backgroundColor = R.color.c0BC286()
            dashedView.isHidden = true
            // custom message text for localization
            if let data = message.formData,
               data.name != nil ||
                data.email != nil ||
                data.phone != nil {
                var text = "personalDataAccepted".localizedFromJSON.appending("\n\n")
                if let name = data.name {
                    text.append("\(name)")
                }
                if let email = data.email {
                    text.append("\n\(email)")
                }
                if let phone = data.phone {
                    text.append("\n+\(phone)")
                }
                titleLabel.text = text
            } else
            if let data = message.formData,
               data.name == nil &&
                data.email == nil &&
                data.phone == nil {
                
                let text = """
                \("personalDataRequestAccepted".localizedFromJSON).
                
                \("personalDataAcceptedWithoutInfo".localizedFromJSON)
                """
                titleLabel.text = text
            } else {
                var text = "personalDataAccepted".localizedFromJSON.appending("\n")
                text.append("name".localizedFromJSON.appending("\n"))
                text.append("email".localizedFromJSON.appending("\n"))
                text.append("phone".localizedFromJSON)
                titleLabel.text = text
            }
        case .personalDataDeclined:
            backView.backgroundColor = R.color.cFF4500()
            dashedView.isHidden = true
            titleLabel.text = "personalDataDeclined".localizedFromJSON
        default:
            backView.backgroundColor = R.color.c333333()
            dashedView.isHidden = true
        }
    }
    
    override func prepareForReuse() {
        titleLabel.text = nil
        timeLabel.text = nil
    }
}

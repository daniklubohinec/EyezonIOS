//
//  StreamTextTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 30.10.2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit

class StreamTextTableViewCell: UITableViewCell {
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var messageText: UILabel!
    
    @IBOutlet weak var defaultIconImageView: UIImageView!
    
    @IBOutlet weak var iconWhiteSubstrateView: UIView!
    @IBOutlet weak var iconBackView: UIView!
    @IBOutlet weak var iconLetterLabel: UILabel!
    
    private let randomColor = UserInGroupColors.colors.randomElement()
    
    var message: Message!
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        // Configure the view for the selected state
    }
    
    override func prepareForReuse() {
        messageText.text = nil
        titleLabel.text = nil
    }
    
    func configure(with message: Message, and user: UserInGroup?, isCoop: Bool) {
        guard let _user = user else {
            titleLabel.text = "\("userOwner".localizedFromJSON)"
            messageText.text = message.messageText
            return
        }
        if !isCoop {
            titleLabel.text = "userOwner".localizedFromJSON
        } else {
            titleLabel.text = _user.isOwner ? _user.name + " • \("userOwner".localizedFromJSON)" : _user.name
        }
        
        messageText.text = message.messageText
        let color = _user.color
        if let letter = _user.name.first {
            defaultIconImageView.isHidden = _user.isOwner ? false : true
            iconWhiteSubstrateView.isHidden = _user.isOwner ? true : false
            iconLetterLabel.isHidden = false
            iconLetterLabel.text = "\(letter)".uppercased()
            iconLetterLabel.textColor = color
            iconBackView.backgroundColor = color?.withAlphaComponent(0.2)
        }
    }
}

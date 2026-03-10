//
//  InDeletedTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 03.08.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit

class InDeletedTableViewCell: UITableViewCell {
    
    @IBOutlet weak var backView: UIView!
    
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var timeLabel: UILabel!
    
    @IBOutlet weak var defaultIconImageView: UIImageView!
    
    @IBOutlet weak var iconWhiteSubstrateView: UIView!
    @IBOutlet weak var iconBackView: UIView!
    @IBOutlet weak var iconLetterLabel: UILabel!
    
    private let randomColor = UserInGroupColors.colors.randomElement()
    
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
        titleLabel.text = "deletedMessageText".localizedFromJSON
        timeLabel.text = message.createdAtAsDate().timeHourMinutes()
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        backView.clipsToBounds = true
        backView.layer.cornerRadius = 10
        backView.layer.maskedCorners = [.layerMaxXMinYCorner, .layerMaxXMaxYCorner, .layerMinXMinYCorner]
    }
    
    override func prepareForReuse() {
        titleLabel.text = nil
        timeLabel.text = nil
    }
}

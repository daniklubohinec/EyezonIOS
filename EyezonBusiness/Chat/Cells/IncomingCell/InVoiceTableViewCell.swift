//
//  InVoiceTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 03.02.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import AVKit
import FDWaveformView

class InVoiceTableViewCell: OutVoiceTableViewCell {
    
    @IBOutlet weak var userImageView: UIImageView!
    
    @IBOutlet weak var defaultIconImageView: UIImageView!
    
    @IBOutlet weak var iconWhiteSubstrateView: UIView!
    @IBOutlet weak var iconBackView: UIView!
    @IBOutlet weak var iconLetterLabel: UILabel!
    
    private let randomColor = UserInGroupColors.colors.randomElement()
    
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
    
    override func layoutSubviews() {
        super.layoutSubviews()
        backView.clipsToBounds = true
        backView.layer.cornerRadius = 10
        backView.layer.maskedCorners = [.layerMaxXMinYCorner, .layerMaxXMaxYCorner, .layerMinXMinYCorner]
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
    }
}

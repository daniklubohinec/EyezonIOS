//
//  InPhotoTableViewCell.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 11.11.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation
import UIKit
import SDWebImage

class InPhotoTableViewCell: UITableViewCell, Deletable {
    
    @IBOutlet weak var backView: UIView!
    @IBOutlet weak var timeLabel: UILabel!
    @IBOutlet weak var photoImageView: UIImageView!
    @IBOutlet weak var defaultIconImageView: UIImageView!
    
    @IBOutlet weak var iconWhiteSubstrateView: UIView!
    @IBOutlet weak var iconBackView: UIView!
    @IBOutlet weak var iconLetterLabel: UILabel!
    
    private let randomColor = UserInGroupColors.colors.randomElement()
    
    let tapGesture = UITapGestureRecognizer()
    
    var message: Message! {
        didSet {
            setupView()
        }
    }
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        backView.layer.cornerRadius = 10
        backView.layer.masksToBounds = true
        
        photoImageView.layer.cornerRadius = 10
        photoImageView.layer.masksToBounds = true
        
        defaultIconImageView.layer.cornerRadius = 10
        defaultIconImageView.layer.masksToBounds = true
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        // Configure the view for the selected state
    }
    
    private func setupView() {
        guard let attachment = message.attachment else {
            return
        }
        
        if attachment.type == .Photo {
            photoImageView.imageFromUrl(url: attachment.src)
            photoImageView.addGestureRecognizer(tapGesture)
            photoImageView.isUserInteractionEnabled = true
        }
        timeLabel.text = message.createdAtAsDate().timeHourMinutes()
    }
    
    override func prepareForReuse() {
        photoImageView.image = nil
        timeLabel.text = nil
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
}

//
//  UserGroupStreamTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 30.08.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import UIKit

class UserGroupStreamTableViewCell: UITableViewCell {
    
    @IBOutlet weak var iconBackView: UIView!
    @IBOutlet weak var iconLetterLabel: UILabel!
    
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var ownerLabel: UILabel!
    
    private let randomColor = UserInGroupColors.colors.randomElement()

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }
    
    func configure(userInGroup: UserInGroup) {
        titleLabel.text = userInGroup.name
        ownerLabel.text = userInGroup.isOwner ? "userOwner".localizedFromJSON : nil
        let color = userInGroup.isOwner ? userInGroup.ownerColor : userInGroup.color
        if let letter = userInGroup.name.first {
            iconLetterLabel.text = "\(letter)".uppercased()
            iconLetterLabel.textColor = color
            iconBackView.backgroundColor = color?.withAlphaComponent(0.18)
        }
    }
}

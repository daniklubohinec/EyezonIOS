//
//  GuestJoinedTableViewCell.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 02.09.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import UIKit

class GuestJoinedTableViewCell: UITableViewCell {
    @IBOutlet private var joinedLabel: UILabel!
    @IBOutlet private var nameLabel: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }

    func configure(guestName: String) {
        joinedLabel.text = "guestJoinedTitle".localizedFromJSON
        nameLabel.text = guestName
    }
}

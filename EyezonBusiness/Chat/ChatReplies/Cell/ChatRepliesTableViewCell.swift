//
//  ChatRepliesTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 20.05.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import UIKit

class ChatRepliesTableViewCell: UITableViewCell {
    
    @IBOutlet weak var backView: UIView!
    @IBOutlet weak var titleLabel: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        // Configure the view for the selected state
    }
}

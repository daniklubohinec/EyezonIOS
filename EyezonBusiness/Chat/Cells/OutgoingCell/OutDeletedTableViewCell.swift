//
//  OutDeletedTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 03.08.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit

class OutDeletedTableViewCell: UITableViewCell {
    
    @IBOutlet weak var backView: UIView!
    
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var timeLabel: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        // Configure the view for the selected state
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        backView.clipsToBounds = true
        backView.layer.cornerRadius = 10
        backView.layer.maskedCorners = [.layerMaxXMinYCorner, .layerMinXMinYCorner, .layerMinXMaxYCorner]
    }
    
    func configure(message: Message) {
        titleLabel.text = "deletedMessageText".localizedFromJSON
        timeLabel.text = message.createdAtAsDate().timeHourMinutes()
    }
    
    override func prepareForReuse() {
        titleLabel.text = nil
        timeLabel.text = nil
    }
}

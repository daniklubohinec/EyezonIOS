//
//  OutAppointmentTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 13.04.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import UIKit

class OutAppointmentTableViewCell: UITableViewCell {
    
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var subtitleLabel: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        // Configure the view for the selected state
    }
    
    func configure(highlight: MessageHighlight) {
        titleLabel.text = highlight.title
        subtitleLabel.text = highlight.subtitle
    }
}

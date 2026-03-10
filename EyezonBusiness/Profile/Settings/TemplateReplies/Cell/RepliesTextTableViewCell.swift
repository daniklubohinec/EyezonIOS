//
//  RepliesTextTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 18.07.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit

class RepliesTextTableViewCell: UITableViewCell {
    
    @IBOutlet weak var titleLabel: UILabel!
    
    func configure(template: TemplateReply) {
        titleLabel.text = template.value
    }
    
    override func prepareForReuse() {
        titleLabel.text = nil
    }
}

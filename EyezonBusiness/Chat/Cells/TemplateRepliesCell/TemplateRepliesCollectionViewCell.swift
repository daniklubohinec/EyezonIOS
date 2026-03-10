//
//  TemplateRepliesCollectionViewCell.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 14.07.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit

class TemplateRepliesCollectionViewCell: UICollectionViewCell {
    
    @IBOutlet weak var textLabel: UILabel!
    @IBOutlet weak var textLabelWidthConstraint: NSLayoutConstraint!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }
    
    override func prepareForReuse() {
        textLabel.text = nil
    }
}

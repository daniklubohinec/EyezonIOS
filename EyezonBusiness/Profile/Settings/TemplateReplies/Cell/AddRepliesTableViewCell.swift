//
//  AddRepliesTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 18.07.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit

class AddRepliesTableViewCell: UITableViewCell {
    
    @IBOutlet weak var titleLabel: UILabel! {
        didSet {
            titleLabel.text = "add".localizedFromJSON
        }
    }
}

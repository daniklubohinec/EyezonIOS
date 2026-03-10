//
//  HoursTableViewCell.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 25.06.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit

class HoursTableViewCell: UITableViewCell {
    
    @IBOutlet weak var hoursLabel: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }
    
    func configure(from: String?, to: String?) {
        if from == nil && to == nil {
            hoursLabel.text = "notSet".localizedFromJSON
        } else {
            guard let from = from, let to = to else {
                return
            }
            hoursLabel.text = "\(from) - \(to)"
        }
    }
    
    override func prepareForReuse() {
        hoursLabel.text = nil
    }
}

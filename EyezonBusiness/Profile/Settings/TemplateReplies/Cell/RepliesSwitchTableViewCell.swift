//
//  RepliesSwitchTableViewCell.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 18.07.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit

class RepliesSwitchTableViewCell: UITableViewCell {
    
    @IBOutlet weak var titleLabel: UILabel! {
        didSet {
            titleLabel.text = "turnOnTemplateReplies".localizedFromJSON
        }
    }
    
    @IBOutlet weak var repliesSwitch: UISwitch! {
        didSet {
            repliesSwitch.isOn = UserStore.shared.user.value?.answerTemplatesEnabled ?? false
        }
    }
}

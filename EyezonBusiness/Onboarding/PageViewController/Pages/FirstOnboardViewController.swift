//
//  FirstOnboardViewController.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 06.06.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import UIKit

class FirstOnboardViewController: UIViewController {

    @IBOutlet weak var imageView: UIImageView!
    
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var subtitleLabel: UILabel!
    
    override func viewDidLoad() {
        super.viewDidLoad()

        titleLabel.text = "firstOnboardTitle".localizedFromJSON
        subtitleLabel.text = "firstOnboardSubtitle".localizedFromJSON
    }
}

//
//  NearestDateCollectionViewCell.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 18.04.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import UIKit

class NearestDateCollectionViewCell: UICollectionViewCell {
    
    @IBOutlet weak var textLabel: UILabel!
    
    override var isSelected: Bool {
        didSet {
            UIView.animate(withDuration: 0.25) {
                self.contentView.backgroundColor = self.isSelected ? R.color.cFF2D55() : R.color.c4F4F4F()
            }
        }
    }
}

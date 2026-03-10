//
//  LoadingView.swift
//  EyezonBusiness
//
//  Created by Ivan Shokurov on 12/2/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit

class LoadingView: UIView {
    
    // MARK: – UI Elements
    @IBOutlet weak var activityIndicatorView: UIActivityIndicatorView?
    
    // MARK: – Initialization
    override init(frame: CGRect) {
        super.init(frame: frame)
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
}

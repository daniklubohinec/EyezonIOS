//
//  UIView.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 03/10/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

extension UIView {
    func round(corners: UIRectCorner, radius: CGFloat) {
        let path = UIBezierPath(roundedRect: bounds, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        let mask = CAShapeLayer()
        mask.frame = bounds
        mask.path = path.cgPath
        self.layer.mask = mask
    }
    
    func pin(to view: UIView, leftOffset: CGFloat = 0, rightOffset: CGFloat = 0, topOffset: CGFloat = 0, bottomOffset: CGFloat = 0) {
        self.translatesAutoresizingMaskIntoConstraints = false
        let constraints = [
            self.leftAnchor.constraint(equalTo: view.leftAnchor, constant: leftOffset),
            self.rightAnchor.constraint(equalTo: view.rightAnchor, constant: rightOffset),
            self.topAnchor.constraint(equalTo: view.topAnchor, constant: topOffset),
            self.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: bottomOffset)
        ]
        NSLayoutConstraint.activate(constraints)
    }
    
    class func fromNib(named: String? = nil) -> Self {
        let name = named ?? "\(Self.self)"
        guard let nib = Bundle.main.loadNibNamed(name, owner: nil, options: nil) else { fatalError("missing expected nib named: \(name)") }
        guard let view = nib.first as? Self else {
            fatalError("view of type \(Self.self) not found in \(nib)") }
        return view
    }
}

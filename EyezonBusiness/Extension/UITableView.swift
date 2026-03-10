//
//  UITableView.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 24.02.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation

func setupTrasparency(_ tableView: UITableView) {
    let gradientMask: CAGradientLayer = CAGradientLayer()
    
    gradientMask.shouldRasterize = true
    gradientMask.rasterizationScale = UIScreen.main.scale
    gradientMask.startPoint = CGPoint(x: 0.5, y: 0.0)
    gradientMask.endPoint = CGPoint(x: 0.5, y: 1.5)
    
    gradientMask.locations = [0.0, 0.15, 0.85, 1.0]
    
    gradientMask.bounds = CGRect(x: 0, y: 0, width: tableView.bounds.width, height: tableView.bounds.height)
    gradientMask.position = tableView.center
    
    // Set up colors
    let transparent = UIColor.clear.cgColor
    let opaque = UIColor.black.cgColor
    
    let adjustedColors = [transparent, opaque]
    
    gradientMask.colors = adjustedColors
    
    // Set mask
    tableView.superview?.layer.mask = gradientMask
    tableView.superview?.backgroundColor = .clear
}

extension UITableViewDataSource {
    func lastIndexPath(_ tableView: UITableView) -> IndexPath? {
        guard let sections = self.numberOfSections?(in: tableView) else { return nil }
        for section in stride(from: sections-1, through: 0, by: -1) {
            let rows = self.tableView(tableView, numberOfRowsInSection: section)
            if rows > 0 {
                return IndexPath(row: rows - 1, section: section)
            }
        }
        return nil
    }
}

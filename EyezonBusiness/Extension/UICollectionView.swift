//
//  UICollectionView.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 24.04.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import Foundation

extension UICollectionView {
    func deselectAllItems(animated: Bool = false) {
        for indexPath in self.indexPathsForSelectedItems ?? [] {
            self.deselectItem(at: indexPath, animated: animated)
        }
    }
}

//
// Created by Pavel Kuhayeu on 11/13/19.
// Copyright (c) 2019 Eyezon. All rights reserved.
//

import Foundation

extension String {
    func trim() -> String {
        return self.trimmingCharacters(in: .whitespaces)
    }
    
    var localizedFromJSON: String {
        return CustomLocalize.shared.localizedString(key: self)
    }
}
extension Collection {
    subscript (safe index: Index) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}

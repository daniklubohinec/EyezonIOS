//
//  WidgetVersion.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 19.08.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation
import RxRelay

enum WidgetVersion: String, CaseIterable, Codable {
    case new
    case old
    
    var title: String {
        switch self {
        case .new:
            return "appVersion2".localizedFromJSON
        case .old:
            return "appVersion1".localizedFromJSON
        }
    }
    var index: Int {
        switch self {
        case .new:
            return 0
        case .old:
            return 1
        }
    }
}

struct WidgetActionSheetItem: ActionSheetItem {
    var version: WidgetVersion
    
    var title: String {
        version.title
    }
    
    init(from version: WidgetVersion) {
        self.version = version
    }
}

final class WidgetVersionManager {
    static let shared = WidgetVersionManager()
    
    static private var selectedVersion: WidgetVersion?
    static var selectedVersionRelay = BehaviorRelay<WidgetVersion?>(value: selectedVersion)
    
    private enum Keys: String {
        case selectedWidgetVersion
    }
    
    private let defaults = UserDefaults.standard
    
    public var isNewWidget: Bool {
        getWidgetVersion() == .new
    }
        
    private init() {
        _ = getWidgetVersion()
    }
    
    func setWidgetVersion(_ value: WidgetVersion) {
        defaults.set(value.rawValue, forKey: Keys.selectedWidgetVersion.rawValue)
        WidgetVersionManager.selectedVersion = value
        WidgetVersionManager.selectedVersionRelay.accept(value)
    }
    
    func getWidgetVersion() -> WidgetVersion? {
        let rawValue = UserDefaults.standard.object(forKey: Keys.selectedWidgetVersion.rawValue) as? String ?? ""
        let value = WidgetVersion(rawValue: rawValue)
        WidgetVersionManager.selectedVersionRelay.accept(value)
        return value
    }
}

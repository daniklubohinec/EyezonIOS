//
//  StreamAlertManager.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 28.07.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation
import UIKit

final class StreamAlertManager {
    static let shared = StreamAlertManager()
    
    private var showAfterUpdateAlert: Bool {
        if "showAfterUpdateAlert".localizedFromJSON == "yes" {
            return true
        } else if "showAfterUpdateAlert".localizedFromJSON == "no" {
            return false
        }
        return false
    }
    
    private var appVersion: String {
        let releaseVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
        let buildVersion = Bundle.main.infoDictionary?["CFBundleVersion"] as? String
        
        var returnString: String?
        
        if let releaseVersion = releaseVersion, let buildVersion = buildVersion {
            returnString = releaseVersion + "." + buildVersion
        }
        
        return returnString ?? ""
    }
    
    private var key: String {
        "latePressed_\(appVersion)"
    }
    
    private var needShow: Bool {
        get {
            UserDefaults.standard.bool(forKey: key)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: key)
        }
    }
    
    private init() { }
    
    func showAlert() {
        if showAfterUpdateAlert && !needShow {
            AlertViewController.showAlert(
                firstAction: (
                    action: {
                        self.needShow = true
                    },
                    title: "afterUpdateAlertFirstAction".localizedFromJSON,
                    comleteAction: true,
                    style: .normal
                ),
                secondAction: (
                    action: {
                        self.needShow = true
                        if let url = URL(string: "afterUpdateAlertLink".localizedFromJSON) {
                            UIApplication.shared.open(url)
                        }
                    },
                    title: "afterUpdateAlertSecondAction".localizedFromJSON,
                    style: .destructive
                ),
                title: "afterUpdateAlertTitle".localizedFromJSON,
                text: "afterUpdateAlertSubtitle".localizedFromJSON
            )
        }
    }
}

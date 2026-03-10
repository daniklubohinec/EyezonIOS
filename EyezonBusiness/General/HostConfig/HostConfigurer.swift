//
//  LatencyChecker.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 19.10.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation
import RxSwift
import SwiftyJSON
import RxRelay

enum Servers: String, CaseIterable {
    case russia = "RU"
    case europe = "EU"
    case usa = "USA"
    case sandbox = "SANDBOX"
}

final class HostConfigurer {
    static var manualSetted: Bool {
        get {
            return UserDefaults.standard.bool(forKey: #function)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: #function)
        }
    }
    private static var selectedServer: Servers? {
        get {
            guard let rawValue = UserDefaults.standard.string(forKey: #function) else {
                return nil
            }
            return Servers(rawValue: rawValue)
        }
        set {
            UserDefaults(suiteName: "group.eyezon")?.set(newValue?.rawValue, forKey: #function)
        }
    }
    static var selectedCountry: Country? {
        get {
            guard let rawValue = UserDefaults.standard.data(forKey: #function) else {
                return nil
            }
            return try? JSONDecoder.decode(rawValue, to: Country.self)
        }
        set {
            guard let data = try? JSONEncoder().encode(newValue) else {
                return
            }
            UserDefaults.standard.set(data, forKey: #function)
            UserDefaults(suiteName: "group.eyezon")?.set(data, forKey: "selectedCountry")
        }
    }
    static var selectedCountryRelay = BehaviorRelay<Country?>(value: selectedCountry)
    
    init() {
        if let selected = HostConfigurer.selectedCountry {
            HostConfigurer.setChoosenCountry(selected)
        }
    }
    
    static func setChoosenCountry(_ country: Country? = nil, onlyServerCode: String? = nil) {
        if WidgetVersionManager.shared.isNewWidget {
            if let country = country {
                selectedCountry = country
                HostConfigurer.selectedCountryRelay.accept(country)
            } else if onlyServerCode == "sandbox" {
                manualSetted = true
                let sandbox = Country(server: "sandbox", name: "Sandbox")
                selectedCountry = sandbox
                HostConfigurer.selectedCountryRelay.accept(sandbox)
                return
            }
            return
        }
        if let country = country {
            selectedCountry = country
            BASE_HOST = "https://server\(country.server).eyezon.online/api"
            streamConnectURL = "wss://wss\(country.server).eyezon.online"
            publishingStreamURL = "https://records\(country.server).eyezon.online"
            HostConfigurer.selectedCountryRelay.accept(country)
        } else if let code = onlyServerCode,
                  let country = CustomLocalize.shared.countries.first(where: { $0.server == code }) {
            selectedCountry = country
            BASE_HOST = "https://server\(country.server).eyezon.online/api"
            streamConnectURL = "wss://wss\(country.server).eyezon.online"
            publishingStreamURL = "https://records\(country.server).eyezon.online"
            HostConfigurer.selectedCountryRelay.accept(country)
        } else if onlyServerCode == "sandbox" {
            manualSetted = true
            let sandbox = Country(server: "sandbox", name: "Sandbox")
            selectedCountry = sandbox
            BASE_HOST = "https://server\(sandbox.server).eyezon.online/api"
            streamConnectURL = "wss://wss\(sandbox.server).eyezon.online"
            publishingStreamURL = "https://records\(sandbox.server).eyezon.online"
            HostConfigurer.selectedCountryRelay.accept(sandbox)
        }
    }
}

var apiUrl: String {
    if WidgetVersionManager.shared.isNewWidget {
        if let selectedCountry = HostConfigurer.selectedCountry, selectedCountry.server == "sandbox" {
            return SANDBOX_SERVERS2.api
        } else if let selectedCountry = HostConfigurer.selectedCountry, selectedCountry.server != "sandbox" {
            return EU_SERVERS2.api
        }
    }
    return BASE_HOST
}

var recordStreamUrl: String {
    if WidgetVersionManager.shared.isNewWidget {
        if let selectedCountry = HostConfigurer.selectedCountry, selectedCountry.server == "sandbox" {
            return SANDBOX_SERVERS2.publishingStream
        } else if let selectedCountry = HostConfigurer.selectedCountry, selectedCountry.server != "sandbox" {
            return EU_SERVERS2.publishingStream
        }
    }
    return publishingStreamURL
}

var newStreamUrl: String {
    if WidgetVersionManager.shared.isNewWidget {
        if let selectedCountry = HostConfigurer.selectedCountry, selectedCountry.server == "sandbox" {
            return SANDBOX_SERVERS2.stream
        } else if let selectedCountry = HostConfigurer.selectedCountry, selectedCountry.server != "sandbox" {
            return EU_SERVERS2.stream
        }
    }
    return streamConnectURL
}

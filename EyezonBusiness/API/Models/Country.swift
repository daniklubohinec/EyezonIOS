//
//  Country.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 29.03.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import Foundation

protocol ActionSheetItem {
    var title: String { get }
}

final class Country: Codable, ActionSheetItem {
    let server: String
    let country: String
    let language: String
    private let ruName: String
    private let enName: String
    private let esName: String
    private let ukrName: String
    private let deName: String
    private let trName: String
//    private let arName: String
    
    var title: String {
        localizedName()
    }
    
    private enum CodingKeys: String, CodingKey {
        case server
        case country
        case language
        case ruName = "ru"
        case enName = "en"
        case esName = "es"
        case ukrName = "uk"
        case deName = "de"
        case trName = "tr"
//        case arName = "ar"
    }
    
    init(server: String, name: String) {
        self.server = server
        self.country = "Sandbox"
        self.language = ""
        self.ruName = name
        self.enName = name
        self.esName = name
        self.ukrName = name
        self.deName = name
        self.trName = name
//        self.arName = name
    }
    
    func localizedName() -> String {
        guard let language = Locale.current.languageCode else {
            return ""
        }
        if language.lowercased().contains("ru") {
            return ruName
        } else if language.lowercased().contains("en") {
            return enName
        } else if language.lowercased().contains("es") {
            return esName
        } else if language.lowercased().contains("ua") {
            return ukrName
        } else if language.lowercased().contains("de") {
            return deName
        } else if language.lowercased().contains("tr") {
            return trName
//        } else if language.lowercased().contains("ar") {
//            return arName
        } else {
            return enName
        }
    }
}

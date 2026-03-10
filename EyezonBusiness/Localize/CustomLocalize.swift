//
//  LocalizeLoader.swift
//  
//
//  Created by Denis Borodavchenko on 06.07.2020.
//

import Foundation
import Alamofire

final class CustomLocalize {
    static let shared = CustomLocalize()
    var localizeDict: [String: String]!
    var countries: [Country] = []
    
    private init() { }
    
    private func loadCountries(completion: @escaping () -> Void) {
        let url = "https://storage.googleapis.com/eyezon_language/countries.json"
        AF.request(url).responseJSON { [weak self] (response) in
            guard let strongSelf = self else {
                return
            }
            guard response.error == nil else {
                return
            }
            guard let json = try? response.result.get() as? [[String: Any]] else {
                return
            }
            do {
                let data = try JSONSerialization.data(withJSONObject: json, options: .fragmentsAllowed)
                let mappedCountries = try JSONDecoder.decode(data, to: [Country].self)
                strongSelf.countries = mappedCountries.sorted { $0.localizedName().lowercased() < $1.localizedName().lowercased() }
                completion()
            } catch {
                completion()
            }
        }
    }
    
    func loadLocalize(for locale: String, completion: @escaping () -> Void) {
        let languagesListUrl = "https://storage.googleapis.com/eyezon_language/ios/languages.json"
        AF.request(languagesListUrl, method: .get).validate().responseJSON { [weak self] (response) in
            guard let strongSelf = self else {
                return
            }
            guard response.error == nil else {
                return
            }
            guard let json = try? response.result.get() as? [String: Any] else {
                return
            }
            strongSelf.loadSpecifiedLocalization(locale: json.keys.contains(locale) ? locale : "en") {
                strongSelf.loadCountries {
                    completion()
                }
            }
        }
    }
    
    private func loadSpecifiedLocalization(locale: String, completion: @escaping () -> Void) {
        let url = "https://storage.googleapis.com/eyezon_language/ios/\(locale).json"
        AF.request(url, method: .get).validate().responseJSON { (response) in
            guard response.error == nil else {
                return
            }
            guard let json = try? response.result.get() as? [String: String] else {
                return
            }
            self.localizeDict = json
            completion()
        }
    }
    
    func localizedString(key: String) -> String {
        return localizeDict?[key] ?? key
    }
}

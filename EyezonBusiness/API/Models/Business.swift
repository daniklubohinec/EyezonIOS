//
//  Business.swift
//  EyezonBusiness
//
//  Created by  MoreBlood on 7/27/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

class Business: Codable {
    
    var _id: String = ""
    var description: String = ""
    var companyLogo: URL = URL.init(fileURLWithPath: "")
    var companyName: String = ""
    var website: URL = URL.init(fileURLWithPath: "")
    var adminId: String = ""
    
    init() {
        
    }
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        _id = try container.decode(String.self, forKey: ._id)
        description = (try? container.decode(String.self, forKey: .description)) ?? ""
        companyName = (try? container.decode(String.self, forKey: .companyName)) ?? ""
        companyLogo = (try? container.decode(URL.self, forKey: .companyLogo)) ?? URL.init(fileURLWithPath: "")
        website = (try? container.decode(URL.self, forKey: .website)) ?? URL.init(fileURLWithPath: "")
        adminId = (try? container.decode(String.self, forKey: .adminId)) ?? ""
    }
}

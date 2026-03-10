//
//  Worker.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 28/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

class Worker: Codable {
    
    var user: User?
    var button: Button = Button()
    var position: String = ""
    
    init() {}
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        user = try container.decode(User.self, forKey: .user)
        button = try container.decode(Button.self, forKey: .button)
        position = try container.decode(String.self, forKey: .position)
    }
}

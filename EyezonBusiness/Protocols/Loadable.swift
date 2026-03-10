//
//  Loadable.swift
//  EyezonBusiness
//
//  Created by Ivan Shokurov on 12/2/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

protocol Loadable: AnyObject {
    func presentLoading()
    func preventLoading()
}

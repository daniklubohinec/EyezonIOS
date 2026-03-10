//
//  UserPermissions.swift
//  EyezonBusiness
//
//  Created by Ivan Shokurov on 12/2/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

public typealias UserPermissionResult = ((_ userGranted: Bool) -> Void)

public protocol UserPermissions: AnyObject {
    func requestCameraPermissionIfNeeded(_ completion: @escaping UserPermissionResult)
    func requestMicrophonePermissionIfNeeded(_ completion: @escaping UserPermissionResult)
}

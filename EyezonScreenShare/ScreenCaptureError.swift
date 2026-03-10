//
//  ScreenCaptureError.swift
//  EyezonScreenShare
//
//  Created by Denis Borodavchenko on 18.01.2022.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation

struct ScreenCaptureError: LocalizedError {
    private let message: String
    var errorDescription: String? {
        message
    }
    
    init(message: String) {
        self.message = message
    }
}

enum ScreenCaptureErrorCodes: String {
    case emptyStream
    
    func asError() -> ScreenCaptureError {
        return ScreenCaptureError(message: self.rawValue)
    }
}

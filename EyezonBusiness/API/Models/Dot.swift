//
//  Dot.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 16.01.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import Foundation

class Dot: Codable {
    var dialogId: String? = ""
    var dot: Coordinates? = Coordinates()
    
    func convertToDrawPoint() -> DrawPoint {
        return DrawPoint(x: dot?.x ?? 0.0, y: dot?.y ?? 0.0, creatingTime: Date().timeIntervalSince1970)
    }
}

class Coordinates: Codable {
    var x: Float?
    var y: Float?
    
    init() { }
    
    init(x: Float, y: Float) {
        self.x = x
        self.y = y
    }
    
    func toPoint() -> CGPoint {
        return .init(x: CGFloat(x ?? 0.0), y: CGFloat(y ?? 0.0))
    }
    
    func notZero() -> Bool {
        return x != .zero && y != .zero
    }
}

class DrawPoint {
    var x: Float = 0.0
    var y: Float = 0.0
    var creatingTime: TimeInterval = 0.0
    var isSkip = false
    
    init(x: Float, y: Float, creatingTime: TimeInterval, isSkip: Bool = false) {
        self.x = x
        self.y = y
        self.creatingTime = creatingTime
        self.isSkip = isSkip
    }
    
    func toPoint() -> CGPoint {
        return CGPoint(x: CGFloat(x), y: CGFloat(y))
    }
}

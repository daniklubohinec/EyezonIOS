//
//  Stopwatch.swift
//  Eyezon
//
//  Created by Danik's MacBook on 04/04/2018.
//  Copyright © 2018 Report Team. All rights reserved.
//

import Foundation

class Stopwatch {
    private var startTime: NSDate?
    
    var elapsedTime: TimeInterval {
        if let startTime = self.startTime {
            return -startTime.timeIntervalSinceNow
        } else {
            return 0
        }
    }
    
    var isRunning: Bool {
        return startTime != nil
    }
    
    func start() {
        startTime = NSDate()
    }
    
    func stop() {
        startTime = nil
    }
}

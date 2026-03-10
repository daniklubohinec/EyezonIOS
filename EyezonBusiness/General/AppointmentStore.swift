//
//  AppointmentStore.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 28.04.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import Foundation

final class AppointmentStore {
    static let shared = AppointmentStore()
    var currentAppointmentsDates: [Date] = []
    
    private init() { }
}

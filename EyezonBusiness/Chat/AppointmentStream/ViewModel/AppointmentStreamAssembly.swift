//
//  AppointmentStreamAssembly.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 22.04.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import Foundation

final class AppointmentStreamAssembly {
    class func controller(with dialog: Dialog, parent: UIViewController?) -> UIViewController? {
        guard let appointmentStreamVC = R.storyboard.chat.appointmentStreamViewController() else {
            return nil
        }
        let viewModel = AppointmentStreamViewModel(dialog: dialog)
        appointmentStreamVC.viewModel = viewModel
        appointmentStreamVC.parentController = parent
        let navEditorViewController: UINavigationController = UINavigationController(rootViewController: appointmentStreamVC)
        return navEditorViewController
    }
}

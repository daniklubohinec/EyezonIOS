//
//  ReturnRequestAssembly.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 24.04.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import Foundation

final class ReturnRequestAssembly {
    class func controller(with dialog: Dialog, delegate: ReturnDelegate?) -> UIViewController? {
        guard let returnRequestVC = R.storyboard.chat.returnRequestViewController() else {
            return nil
        }
        let viewModel = ReturnRequestViewModel(dialog: dialog)
        returnRequestVC.viewModel = viewModel
        returnRequestVC.delegate = delegate
        let navEditorViewController: UINavigationController = UINavigationController(rootViewController: returnRequestVC)
        return navEditorViewController
    }
}

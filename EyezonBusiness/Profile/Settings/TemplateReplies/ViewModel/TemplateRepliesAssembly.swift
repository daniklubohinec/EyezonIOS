//
//  TemplateRepliesAssembly.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 19.05.23.
//  Copyright © 2023 Eyezon. All rights reserved.
//

import Foundation

final class TemplateRepliesAssembly {
    class func controller(delegate: TemplateRepliesInputViewControllerDelegate?, index: TemplateReply?) -> UIViewController? {
        guard let templateRepliesVC = R.storyboard.profile.templateRepliesInputViewController() else {
            return nil
        }
        templateRepliesVC.delegate = delegate
        templateRepliesVC.editingReply = index
        let navEditorViewController: UINavigationController = UINavigationController(rootViewController: templateRepliesVC)
        return navEditorViewController
    }
}

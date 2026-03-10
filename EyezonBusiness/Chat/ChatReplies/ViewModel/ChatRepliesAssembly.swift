//
//  ChatRepliesAssembly.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 10.08.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation

final class ChatRepliesAssembly {
    class func controller(delegate: ChatRepliesDelegate?) -> UIViewController? {
        guard let chatRepliesVC = R.storyboard.chat.chatRepliesViewController() else {
            return nil
        }
        chatRepliesVC.delegate = delegate
        let navEditorViewController: UINavigationController = UINavigationController(rootViewController: chatRepliesVC)
        return navEditorViewController
    }
}

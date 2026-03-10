//
//  PushNotificationHandler.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 16/12/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation
import RxSwift
import RxRelay
import SwiftyJSON

final class PushNotificationHandler {
    private enum PushType: String {
        case message = "TEXT"
        case dialog = "DIALOG"
    }
    
    static let shared = PushNotificationHandler()
    private let profileApi = ProfileApi.shared
    private let disposeBag = DisposeBag()
    private var dialogs = BehaviorRelay<[Dialog]>.init(value: [])
    private var currentDialogId: String?
    
    private init() { }
    
    private func loadData(delay: RxTimeInterval, completion: @escaping() -> Void) {
        guard let userId = UserStore.shared.user.value?._id else {
            return
        }
        dialogs.accept([])
        profileApi.getDialogs(userId: userId, type: .Accepted, limit: 20, offset: 0)!
            .delay(delay, scheduler: MainScheduler.instance)
            .asObservable()
            .map({ $0.data })
            .bind(to: dialogs)
            .disposed(by: disposeBag)
        dialogs.asSingle().subscribe { (_) in
            DispatchQueue.main.async {
                completion()
            }
        }
        .disposed(by: disposeBag)
    }
    
    private func getDialogDetail(dialogId: String, completion: @escaping (_ dialog: Dialog?, _ error: Error?) -> Void) {
        profileApi.getDialog(dialogId: dialogId)
            .delay(.milliseconds(500), scheduler: MainScheduler.asyncInstance)
            .asObservable()
            .subscribe { (dialog) in
                completion(dialog, nil)
            } onError: { (error) in
                completion(nil, error)
                print(error)
            }
            .disposed(by: disposeBag)
    }
    
    public func openDialog(dialogId: String) {
        loadData(delay: .milliseconds(500)) { [weak self] in
            guard let strongSelf = self else {
                return
            }
            guard let delegate = UIApplication.shared.delegate as? AppDelegate,
                  let topVC = delegate.window?.topViewController() else {
                return
            }
            let chatVC = R.storyboard.chat.chatViewController()
            chatVC?.modalPresentationStyle = .fullScreen
            chatVC?.dialog = strongSelf.getDialog(dialogId: dialogId)
            if topVC is ChatViewController {
                if let topChatVC = topVC as? ChatViewController, topChatVC.dialog?._id != dialogId {
                    topVC.dismiss(animated: true) {
                        guard let delegate = UIApplication.shared.delegate as? AppDelegate,
                              let newTopVC = delegate.window?.topViewController() else {
                            return
                        }
                        newTopVC.present(chatVC, animated: true)
                    }
                }
            } else {
                topVC.present(chatVC, animated: true)
            }
            strongSelf.removeDeliveredNotifications(for: dialogId)
        }
    }
    
    private func getDialog(dialogId: String) -> Dialog? {
        return dialogs.value.first(where: { $0._id == dialogId })
    }
    
    func handleInApp(userInfo: [AnyHashable: Any]) -> UNNotificationPresentationOptions {
        if let delegate = UIApplication.shared.delegate as? AppDelegate, !delegate.background {
            return []
        }
        var _userInfo = userInfo
        if userInfo.count == 1 {
            guard let aps = userInfo["aps"] as? [String: Any],
                  let alert = aps["alert"] as? [String: Any],
                  let title = alert["title"] as? [String: Any] else {
                return []
            }
            _userInfo = title
        }
        if _userInfo["type"] as? String != nil, let dialogId = userInfo["dialogId"] as? String {
            guard let delegate = UIApplication.shared.delegate as? AppDelegate else {
                return []
            }
            if let topVC = delegate.window?.topViewController() as? ChatViewController, topVC.dialog?._id == dialogId {
                return []
            } else if let topVC = delegate.window?.topViewController() as? StreamViewController {
                return []
            }
            return [.banner]
        } else if let delegate = UIApplication.shared.delegate as? AppDelegate, delegate.window?.topViewController() is ChatViewController {
            if let dialogId = _userInfo["dialogId"] as? String,
               _userInfo["type"] == nil,
               let currentDialogId = currentDialogId,
               dialogId == currentDialogId {
                return []
            }
            return [.banner]
        } else {
            guard let delegate = UIApplication.shared.delegate as? AppDelegate,
                  let topVC = delegate.window?.topViewController() as? MainViewController,
                  let mainPage = delegate.window?.topViewController()?.children[safe: 0] as? MainPageViewController,
                  let homeVC = mainPage.orderedViewControllers[safe: 0] as? HomeViewController else {
                return []
            }
            let currentTab = topVC.currentTab()
            switch homeVC.selectedIndex {
            case 0:
                return currentTab == 0 ? [] : [.banner]
            case 1, 2:
                return [.banner]
            default:
                return []
            }
        }
    }
    
    private func showAlertOfAcceptedRequest() {
        AlertViewController.showAlert(
            firstAction: (
                action: {  },
                title: "close".localizedFromJSON,
                comleteAction: true,
                style: .destructive
            ),
            secondAction: (
                action: nil,
                title: "",
                style: .normal
            ),
            title: "requestAcceptedTitle".localizedFromJSON,
            text: "requestAcceptedSubtitle".localizedFromJSON
        )
    }
    
    private func showAlert(with dialogId: String) {
        getDialogDetail(dialogId: dialogId) { (dialog, error) in
            guard let dialog = dialog else {
                if case .Error(code: let code, type: _, message: _) = (error as? HTTPSService.API), code == "404" {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        self.showAlertOfAcceptedRequest()
                    }
                }
                return
            }
            if WidgetVersionManager.shared.isNewWidget {
                if dialog.state == .Accepted {
                    guard let participants = dialog.sessionParticipants?.filter({ $0.type == .STREAMER }),
                          let straemerId = participants.compactMap({ $0.userId }).first else { return }
                    
                    if straemerId != UserStore.shared.user.value?.id {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                            self.showAlertOfAcceptedRequest()
                        }
                    }
                }
                return
            }
            if !dialog.worker.isEmpty, dialog.worker != UserStore.shared.user.value?._id {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    self.showAlertOfAcceptedRequest()
                }
            }
        }
    }
    
    func handleSilent(userInfo: [AnyHashable: Any], completion: @escaping (() -> Void)) {
        defer { completion() }
        if let delId = userInfo["del-id"] as? String {
            UNUserNotificationCenter.current().getDeliveredNotifications { notifications in
                var notificationId = ""
                notifications.forEach { notification in
                    if let aps = notification.request.content.userInfo["aps"] as? [String: Any],
                       let alert = aps["alert"] as? [String: Any],
                       let title = alert["title"] as? [String: Any],
                       let id = title["notificationId"] as? String,
                       delId.lowercased() == id.lowercased() {
                        notificationId = notification.request.identifier
                    }
                }
                UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [notificationId])
            }
        }
    }
    //swiftlint:disable cyclomatic_complexity
    func handle(userInfo: [AnyHashable: Any]) {
        let key = WidgetVersionManager.shared.isNewWidget ? "sessionId" : "dialogId"
        guard let typeString = userInfo["type"] as? String, let pushType = PushType(rawValue: typeString) else {
            if let aps = userInfo["aps"] as? [String: Any],
               let alertDict = aps["alert"] as? [String: Any],
               let titleDict = alertDict["title"] as? [String: Any] {
                let dialogId: String = {
                    if let dialogId = titleDict[key] as? String {
                        return dialogId
                    } else if let id = titleDict[key] as? Int {
                        return "\(id)"
                    }
                    return ""
                }()
                let type: PushType = {
                    if let type = titleDict["type"] as? String, let pushType = PushType(rawValue: type) {
                        return pushType
                    }
                    return .dialog
                }()
                
                if !dialogId.isEmpty {
                    if type == .dialog {
                        openActive(dialogId: dialogId)
                    } else if type == .message {
                        openDialog(dialogId: dialogId)
                    }
                }
            } else if let dialogId = userInfo[key] as? String {
                openDialog(dialogId: dialogId)
                return
            } else if let dialogId = userInfo[key] as? Int {
                openDialog(dialogId: "\(dialogId)")
                return
            }
            if let aps = userInfo["aps"] as? [String: Any],
               let alertDict = aps["alert"] as? [String: Any],
               let titleDict = alertDict["title"] as? [String: Any] {
                let dialogId: String = {
                    if let dialogId = titleDict[key] as? String {
                        return dialogId
                    } else if let id = titleDict[key] as? Int {
                        return "\(id)"
                    }
                    return ""
                }()
                if !dialogId.isEmpty {
                    openActive(dialogId: dialogId)
                }
            }
            if let aps = userInfo["aps"] as? [String: Any],
               let alertDict = aps["alert"] as? [String: Any],
               let titleDict = alertDict["title"] as? [String: Any],
               let typeString = titleDict["type"] as? String,
               let type = PushType(rawValue: typeString) {
                let dialogId: String = {
                    if let dialogId = titleDict[key] as? String {
                        return dialogId
                    } else if let id = titleDict[key] as? Int {
                        return "\(id)"
                    }
                    return ""
                }()
                if !dialogId.isEmpty {
                    switch type {
                    case .message:
                        openDialog(dialogId: dialogId)
                    case .dialog:
                        showAlert(with: dialogId)
                    }
                }
            }
            return
        }
        switch pushType {
        case .message:
            guard let dialogId = userInfo[key] as? String else {
                return
            }
            openDialog(dialogId: dialogId)
        case .dialog:
            guard let dialogId = userInfo[key] as? String else {
                return
            }
            showAlert(with: dialogId)
        }
    }
    
    func setCurrentDialogId(_ value: String?) {
        currentDialogId = value
    }
    
    func openActive(dialogId: String) {
        var delay = 0.0
        if let delegate = UIApplication.shared.delegate as? AppDelegate, let vc = delegate.window?.topViewController() as? ChatViewController {
            vc.dismiss(animated: true)
            delay = 1.0
        } else {
            delay = 2.0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let delegate = UIApplication.shared.delegate as? AppDelegate,
                  let topVC = delegate.window?.topViewController() as? MainViewController,
                  let mainPage = delegate.window?.topViewController()?.children[safe: 0] as? MainPageViewController,
                  let homeVC = mainPage.orderedViewControllers[safe: 0] as? HomeViewController else {
                return
            }
            homeVC.changeSegment(index: 0)
            topVC.setCurrentTab(0)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                self?.getDialogDetail(dialogId: dialogId, completion: { dialog, _ in
                    guard let dialog = dialog else {
                        return
                    }
                    NotificationToastController.shared.acceptedDialogIdRelay.accept(dialog)
                    self?.showAlert(with: dialogId)
                })
            }
        }
    }
    
    private func removeDeliveredNotifications(for dialogId: String) {
        UNUserNotificationCenter.current().getDeliveredNotifications { (notifications) in
            var currentChatNotificationsIdentifiers = [String]()
            notifications.forEach { (notification) in
                guard let notificationChatId = notification.request.content.userInfo["dialogId"] as? String,
                      notificationChatId == dialogId else {
                    return
                }
                currentChatNotificationsIdentifiers.append(notification.request.identifier)
            }
            if !currentChatNotificationsIdentifiers.isEmpty {
                UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: currentChatNotificationsIdentifiers)
            }
        }
    }
}

//
//  NotificationToastController.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 26.07.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation
import UIKit
import AudioToolbox
import RxSwift
import RxRelay

final class NotificationToastController {
    static let shared = NotificationToastController()

    /// Nested types
    enum Constants {
        static let duration: TimeInterval = 8
    }
    
    // MARK: - Private properties
    private var toastView: NotificationToastView?
    private var toastViewHeightConstraint: NSLayoutConstraint?
    private var topConstraint: NSLayoutConstraint?
    private var hideTimer: Timer = Timer()
    private var keyWindow: UIWindow? {
        guard let keyWindow = UIApplication.shared.windows.filter({ $0.isKeyWindow }).first else {
            return nil
        }
        return keyWindow
    }
    private var disposeBag = DisposeBag()
    private var currentDialogId: String?
    private var currentSessionId: Int?
    var acceptedDialogIdRelay: BehaviorRelay<Dialog?> = .init(value: nil)
    private var needShowNotification: Bool {
        (UserStore.shared.user.value?.state ?? .Away) == .Active
    }
    private lazy var swipeRecognizer: UISwipeGestureRecognizer = {
        let recognizer = UISwipeGestureRecognizer(target: self, action: #selector(dismissNotification))
        recognizer.direction = .up
        return recognizer
    }()
    // MARK: - Public properties
    
    var acceptedDialogIdObservable: Observable<Dialog> {
        acceptedDialogIdRelay.asObservable().compactMap { $0 }.distinctUntilChanged()
    }
    
    // MARK: - Lifecycle
    
    private init() {
        Socket.shared.events.observe(on: MainScheduler.asyncInstance)
            .delay(.seconds(1), scheduler: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] event in
                switch event {
                case is NewRequestEvent:
                    guard let dialog = (event as? NewRequestEvent)?.request else {
                        return
                    }
                    if self?.toastView != nil {
                        self?.dismiss(true)
                        self?.showNewRequestNotificaiton(dialog: dialog)
                    } else {
                        self?.showNewRequestNotificaiton(dialog: dialog)
                    }
                case is NewChatMessageEvent:
                    if WidgetVersionManager.shared.isNewWidget {
                        guard let newMessage = (event as? NewChatMessageEvent)?.message, newMessage.sessionParticipant?.sessionId != self?.currentSessionId else {
                            return
                        }
                        if newMessage.highlight == .streamerRequest || newMessage.highlight == .success || newMessage.highlight == .fail {
                            return
                        }
                        if self?.toastView != nil {
                            self?.dismiss(true)
                            self?.showMessageNotificaiton(message: newMessage)
                        } else {
                            self?.showMessageNotificaiton(message: newMessage)
                        }
                    } else {
                        guard let newMessage = (event as? NewChatMessageEvent)?.message, newMessage.dialog != self?.currentDialogId else {
                            return
                        }
                        if newMessage.highlight == .streamerRequest || newMessage.highlight == .success || newMessage.highlight == .fail {
                            return
                        }
                        if self?.toastView != nil {
                            self?.dismiss(true)
                            self?.showMessageNotificaiton(message: newMessage)
                        } else {
                            self?.showMessageNotificaiton(message: newMessage)
                        }
                    }
                default:
                    break
                }
            })
            .subscribe()
            .disposed(by: disposeBag)
    }
    
    // MARK: - Public methods
    
    func setCurrentDialogId(_ value: String?) {
        currentDialogId = value
    }
    
    func setCurrentSessionId(_ value: Int?) {
        currentSessionId = value
    }
    
    // MARK: - Private methods
    
    private func showNotification(type: ToastType) {
        guard let keyWindow = keyWindow else {
            return
        }
        guard needToShow(type: type) else {
            return
        }
        
        let notificationSoundID: SystemSoundID = 1315
        AudioServicesPlayAlertSound(notificationSoundID)
        
        self.toastView = NotificationToastView(type: type)
        toastView?.translatesAutoresizingMaskIntoConstraints = false
        toastView?.addGestureRecognizer(swipeRecognizer)
        guard let view = self.toastView else {
            return
        }
        keyWindow.addSubview(view)

        let leadingConstraint = NSLayoutConstraint(item: view, attribute: .leading, relatedBy: .equal, toItem: keyWindow, attribute: .leading, multiplier: 1, constant: 0)
        let trailingConstraint = NSLayoutConstraint(item: view, attribute: .trailing, relatedBy: .equal, toItem: keyWindow, attribute: .trailing, multiplier: 1, constant: 0)
        self.toastViewHeightConstraint = NSLayoutConstraint(item: view, attribute: .height, relatedBy: .equal, toItem: nil, attribute: .notAnAttribute, multiplier: 1, constant: view.height)
        self.topConstraint = NSLayoutConstraint(item: view, attribute: .top, relatedBy: .equal, toItem: keyWindow, attribute: .top, multiplier: 1, constant: -view.height)
        keyWindow.addConstraints([self.topConstraint!, leadingConstraint, trailingConstraint, self.toastViewHeightConstraint!])
        keyWindow.layoutIfNeeded()
        
        UIView.animate(withDuration: 0.3, delay: 0.0, options: .curveEaseOut, animations: {
            self.configureConstraint(for: true)
            self.configureStatusBar(for: true)
        }, completion: { (_ finished) in
            if finished {
                self.hideTimer = Timer.scheduledTimer(timeInterval: Constants.duration, target: self, selector: #selector(self.hideTimerSelector(_:)), userInfo: true, repeats: false)
            }
        })
    }
        
    private func dismiss(_ animated: Bool, completion: (() -> Void)? = nil) {
        guard toastView != nil else {
            completion?()
            return
        }
        
        hideTimer.invalidate()
        
        UIView.animate(withDuration: animated ? 0.3 : 0.0, delay: 0, options: .curveEaseOut, animations: {
            self.configureConstraint(for: false)
        }, completion: { (_ finished) in
            if finished {
                self.configureStatusBar(for: false)
                completion?()
            }
        })
    }

    private func configureStatusBar(for presentingToast: Bool) {
        keyWindow?.windowLevel = .statusBar + 1
    }
    
    private func configureConstraint(for presentingToast: Bool) {
        guard let toastView = self.toastView else {
            return
        }
        if presentingToast {
            self.topConstraint?.constant = 52.0
        } else {
            self.topConstraint?.constant = -toastView.frame.size.height
        }
        keyWindow?.layoutIfNeeded()
    }
    
    @objc
    private func hideTimerSelector(_ timer: Timer) {
        let animated = (timer.userInfo as? Bool) ?? false
        dismiss(animated, completion: nil)
    }
    
    private func showMessageNotificaiton(message: Message) {
        guard needShowNotification else {
            return
        }
        let openChatAction: EmptyAction = { [weak self] in
            guard let id = message.dialog else {
                return
            }
            self?.openChat(dialogId: id)
            self?.dismiss(true)
        }
        var text = message.messageText
        if let attach = message.attachment, attach.type == .Audio {
            text = "push_content_text_new_voice_message".localizedFromJSON
        } else if text.isEmpty {
            text = "push_content_text_new_message".localizedFromJSON
        }
        let type = ToastType.message(text, openChatAction)
        showNotification(type: type)
    }
    
    private func showNewRequestNotificaiton(dialog: Dialog) {
        guard needShowNotification else {
            return
        }
        let acceptAction: EmptyAction = { [weak self] in
            PushNotificationHandler.shared.openActive(dialogId: dialog._id)
            var delay = 0.0
            if let delegate = UIApplication.shared.delegate as? AppDelegate,
                delegate.window?.topViewController() is ChatViewController {
                delay = 1.0
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                self?.acceptedDialogIdRelay.accept(dialog)
            }
            self?.dismiss(true)
        }
        
        let rejectAction: EmptyAction = { [weak self] in
            self?.dismiss(true)
        }
        let type = ToastType.request(dialog.title, (acceptAction, rejectAction))
        showNotification(type: type)
    }
    
    private func openChat(dialogId: String) {
        guard let userId = UserStore.shared.user.value?._id else {
            return
        }
        guard let delegate = UIApplication.shared.delegate as? AppDelegate,
              let topVC = delegate.window?.topViewController() else {
            return
        }
        // topVC.presentLoading()
        ProfileApi.shared.getDialogs(userId: userId, type: .Accepted, limit: 20, offset: 0)!
            .asObservable()
            .map({ $0.data })
            .do(onNext: { dialogs in
                DispatchQueue.main.async {
                    guard let delegate = UIApplication.shared.delegate as? AppDelegate,
                          let topVC = delegate.window?.topViewController() else {
                        return
                    }
                    guard let dialog = dialogs.first(where: { $0._id == dialogId }) else {
                        return
                    }
                    // topVC.hideLoading()
                    let chatVC = R.storyboard.chat.chatViewController()
                    chatVC?.modalPresentationStyle = .fullScreen
                    chatVC?.dialog = dialog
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
                }
            })
            .subscribe()
            .disposed(by: disposeBag)
    }
    
    private func needToShow(type: ToastType) -> Bool {
        guard let keyWindow = keyWindow else {
            return false
        }
        if keyWindow.topViewController() is StreamViewController {
            return false
            //        } else if let topVC = keyWindow.topViewController() as? ChatViewController, currentDialogIdInt == topVC.dialog?.id {
        } else if let topVC = keyWindow.topViewController() as? ChatViewController, currentDialogId == topVC.dialog?._id {
            if case .message = type {
                return true
            }
        }
        if case .request = type {
            guard let delegate = UIApplication.shared.delegate as? AppDelegate,
                  let topVC = delegate.window?.topViewController() as? MainViewController,
                  let mainPage = delegate.window?.topViewController()?.children[safe: 0] as? MainPageViewController,
                  let homeVC = mainPage.orderedViewControllers[safe: 0] as? HomeViewController else {
                      return true
                  }
            let currentTab = topVC.currentTab()
            switch homeVC.selectedIndex {
            case 0:
                return currentTab != 0
            case 1, 2:
                return true
            default:
                return false
            }

        }
        return true
    }
    
    @objc
    private func dismissNotification() {
        dismiss(true)
    }
}

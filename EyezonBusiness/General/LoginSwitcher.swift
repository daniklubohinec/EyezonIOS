//
// Created by Pavel Kuhayeu on 9/24/19.
// Copyright (c) 2019 Eyezon. All rights reserved.
//

import Foundation
import RxSwift

class LoginSwitcher {
    
    var isLoggedIn: Bool?
    
    func updateRootViewController(application: UIApplication, disposeBag: DisposeBag) {
        NotificationCenter.default.addObserver(self, selector: #selector(willEnterForeground),
                                               name: UIApplication.willEnterForegroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(didEnterBackground),
                                               name: UIApplication.didEnterBackgroundNotification, object: nil)
        UserStore.shared.user
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] user in
                guard let strongSelf = self else { return }
                var rootViewController: UIViewController?
                if let isLoggedIn = strongSelf.isLoggedIn {
                    Socket.shared.disconnectByLogout = strongSelf.isLoggedIn ?? false
                    if (user == nil) && isLoggedIn {
                        rootViewController = R.storyboard.logIn.logInViewController()
                        Socket.shared.disconnect()
                        strongSelf.isLoggedIn = false
                    } else if (user != nil) && !isLoggedIn {
                        rootViewController = R.storyboard.main.main()
                        Socket.shared.configureManager()
                        Socket.shared.connect()
                        Socket.shared.enterSocketEmit()
                        strongSelf.isLoggedIn = true
                    }
                } else {
                    if user == nil {
                        Socket.shared.disconnectByLogout = true
                        if UserDefaults.standard.bool(forKey: "onboardingShown") == false {
                            rootViewController = R.storyboard.onboarding.onboardingViewController()
                        } else {
                            rootViewController = R.storyboard.logIn.logInViewController()
                        }
                        Socket.shared.disconnect()
                        strongSelf.isLoggedIn = false
                    } else {
                        Socket.shared.disconnectByLogout = false
                        rootViewController = R.storyboard.main.main()
                        Socket.shared.configureManager()
                        Socket.shared.connect()
                        strongSelf.isLoggedIn = true
                    }
                }
                if rootViewController != nil {
                    let appDelegate = application.delegate as? AppDelegate
                    appDelegate?.window?.topViewController()?.dismiss(animated: false)
                    appDelegate?.window?.rootViewController = rootViewController
                }
            })
            .subscribe()
            .disposed(by: disposeBag)
    }
    
    @objc
    private func willEnterForeground() {
        Socket.shared.disconnect()
        Socket.shared.connect()
        Socket.shared.enterSocketEmit()
    }
    
    @objc
    private func didEnterBackground() {
        Socket.shared.disconnect()
    }
}

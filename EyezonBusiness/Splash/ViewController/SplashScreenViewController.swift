//
//  SplashScreenViewController.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 06.07.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import UIKit
import RxSwift

final class SplashScreenViewController: UIViewController {
    let loginSwitcher = (UIApplication.shared.delegate as? AppDelegate)?.loginSwitcher
    let disposeBag = (UIApplication.shared.delegate as? AppDelegate)?.disposeBag
    
    override func viewDidLoad() {
        super.viewDidLoad()
        newAppStoreVersionAlertShown = false
        //        CustomLocalize.shared.loadLocalize(for: Locale.current.currentLang) { [weak self] in
        CustomLocalize.shared.loadLocalize(for: Locale.current.languageCode ?? "en") { [weak self] in
            guard let strongSelf = self else {  return }
            guard let refreshToken = UserStore.shared.user.value?.tokens?.refreshToken else {
                strongSelf.loginSwitcher!.updateRootViewController(application: UIApplication.shared, disposeBag: strongSelf.disposeBag!)
                return
            }
            DispatchQueue.main.async {
                HTTPSService.shared.refreshToken(
                    body: RefreshTokenBody(refreshToken: refreshToken)
                )
                .observe(on: MainScheduler.asyncInstance)
                .do(onSuccess: { _ in
                    DispatchQueue.main.async {
                        strongSelf.loginSwitcher!.updateRootViewController(application: UIApplication.shared, disposeBag: strongSelf.disposeBag!)
                    }
                }, onError: { error in
                    if let error = error as? HTTPSService.API {
                        if case .Error(let code, _, _) = error, (code == "400" || code == "401") {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                AlertViewController.showAlert(
                                    firstAction: (
                                        action: { [weak self] in self?.logout() },
                                        title: "close".localizedFromJSON,
                                        comleteAction: true,
                                        style: .destructive
                                    ),
                                    title: "error".localizedFromJSON,
                                    text: "logoutErrorSubtitle".localizedFromJSON
                                )
                            }
                        }
                    }
                })
                .subscribe()
                .disposed(by: strongSelf.disposeBag!)
            }
        }
    }
    
    private func logout() {
        guard let user = UserStore.shared.user.value else {
            return
        }
        if WidgetVersionManager.shared.isNewWidget {
            ProfileNetwork.shared.logout().subscribe().disposed(by: disposeBag!)
        } else {
            let delegate = UIApplication.shared.delegate as? AppDelegate
            AuthApi.shared.resetRefreshToken(body: UserIdBody(userId: user._id), and: delegate?.pushToken ?? "")
                .subscribe()
                .disposed(by: disposeBag!)
        }
        UserStore.shared.user.accept(nil)
        DispatchQueue.main.async { [weak self] in
            guard let strongSelf = self else {
                return
            }
            strongSelf.loginSwitcher!.updateRootViewController(application: UIApplication.shared, disposeBag: strongSelf.disposeBag!)
        }
    }
}

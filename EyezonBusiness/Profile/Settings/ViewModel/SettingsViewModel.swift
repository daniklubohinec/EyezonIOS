//
//  SettingsViewModel.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 22/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

class SettingsViewModel {
    
    private var _logOutEvents = BehaviorRelay<Void?>.init(value: nil)
    public var logOutEvents: Observable<Void>
    
    private let disposeBag = DisposeBag()
    private let authApi: AuthApiProtocol? = AuthApi.shared
    private let profileApi = ProfileApi.shared
    
    init() {
        logOutEvents = _logOutEvents
            .asObservable()
            .flatMap({ (err) -> Observable<Void> in
                guard let _err = err else {
                    return Observable.empty()
                }
                return Observable.just(_err)
            })
            .share(replay: 1)
    }
    
    func logout(completion: (() -> Void)? = nil) {
        if WidgetVersionManager.shared.isNewWidget {
            guard let user = UserStore.shared.user.value else {
                return
            }
            profileApi.switchState(userId: user._id, state: .Away).concat(ProfileNetwork.shared.logout())
                .subscribe(onCompleted: { [weak self] in
                    UserStore.shared.user.accept(nil)
                    UserStore.shared.newApiToken = nil
                    self?._logOutEvents.accept(())
                    completion?()
                }, onError: { [weak self] error in
                    UserStore.shared.user.accept(nil)
                    UserStore.shared.newApiToken = nil
                    self?._logOutEvents.accept(())
                }, onDisposed: { })
                .disposed(by: disposeBag)
            return
        } else {
            UserStore.shared.user
                .observe(on: MainScheduler.asyncInstance)
                .flatMap { [weak self] _user -> Observable<DefaultResponse> in
                    guard let self = self else {
                        return Observable.empty()
                    }
                    guard let user = _user else {
                        return Observable.empty()
                    }
                    guard let api = self.authApi, let delegate = UIApplication.shared.delegate as? AppDelegate else {
                        return Observable.empty()
                    }
                    self.profileApi
                        .switchState(userId: user._id, state: UserState.Away, isLogOut: true)
                        .subscribe()
                        .disposed(by: self.disposeBag)
                    UserStore.shared.isLoggedOut = true
                    if WidgetVersionManager.shared.isNewWidget {
                        UserStore.shared.user.accept(nil)
                        UserStore.shared.newApiToken = nil
                        return .just(DefaultResponse())
                    }
                    return api.resetRefreshToken(body: UserIdBody(userId: user._id), and: delegate.pushToken ?? "").asObservable()
                }
                .do(onNext: { [weak self] _ in
                    guard let self = self else {
                        return
                    }
                    self._logOutEvents.accept(())
                    completion?()
                })
                .subscribe()
                    .disposed(by: disposeBag)
                    }
    }
}

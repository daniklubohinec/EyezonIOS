//
//  LogInViewModel.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 12/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa
import Firebase

enum TokenError: Error {
    case delegateNil(String)
    case tokenNil(String)
}

class LogInViewModel {
    
    public let payloadIsValid: Observable<Bool>
    public let loginIsValid: Observable<Bool>
    public let passwordIsValid: Observable<Bool>
    private let agreementsIsValid: Observable<Bool>
    public let inProgress = BehaviorRelay<Bool>.init(value: false)
    public let isCountrySelected = BehaviorRelay<Bool>.init(value: false)
    public let isVersionSelected = BehaviorRelay<Bool>.init(value: false)
    
    private var _errors = BehaviorRelay<HTTPSService.API?>.init(value: nil)
    public var errors: Observable<HTTPSService.API>
    
    private let authBody = BehaviorRelay<AuthBody?>.init(value: nil)
    private let disposeBag = DisposeBag()
    private let authApi: AuthApiProtocol? = AuthApi.shared
    private var profileApi: ProfileApiProtocol? = ProfileApi.shared
    
    init(login: Observable<String>, password: Observable<String>, agreements: Observable<Bool>) {
        loginIsValid = login.map { !$0.isEmpty }.share(replay: 1)
        passwordIsValid = password.map { !$0.isEmpty }.share(replay: 1)
        agreementsIsValid = agreements.share(replay: 1)
        
        payloadIsValid = Observable.combineLatest(loginIsValid, passwordIsValid, agreementsIsValid) { (login, email, agreements) in
            return login && email && agreements
        }
        .share(replay: 1)
        
        Observable.combineLatest(login, password)
            .map({ (arg0) -> AuthBody in
                let (login, password) = arg0
                return AuthBody(email: login, password: password, apnToken: "")
            })
            .bind(to: authBody)
            .disposed(by: disposeBag)
        
        errors = _errors
            .asObservable()
            .flatMap({ (err) -> Observable<HTTPSService.API> in
                guard let _err = err else { return Observable.empty() }
                return Observable.just(_err)
            })
            .share(replay: 1)
        _ = HostConfigurer()
    }
    
    public func login() -> Single<User> {
        guard let _authBody = authBody.value, let authApi = authApi, let profileApi = profileApi else {
            return Single.never()
        }
        
        inProgress.accept(true)
        return Single<String>.create { single -> Disposable in
            if let delegate = UIApplication.shared.delegate as? AppDelegate {
                if let token = delegate.pushToken {
                    single(.success(token))
                } else {
                    single(.success(""))
                }
            } else {
                single(.failure(TokenError.delegateNil("AppDelegate is nil")))
            }
            return Disposables.create()
        }.flatMap { token -> Single<User> in
            let authBody = AuthBody(email: _authBody.email, password: _authBody.password, apnToken: token)
            return authApi.signIn(body: authBody)
        }.do(onError: { [weak self] error in
            guard let strongSelf = self else { return }
            strongSelf.inProgress.accept(false)
            strongSelf._errors.accept(error as? HTTPSService.API)
        }).flatMap { user in
            return profileApi.switchState(
                userId: user._id,
                state: .Away,
                isLogOut: false,
                accessToken: user.tokens?.accessToken ?? ""
            ).andThen(.just(user))
        }.do(onSuccess: { [weak self] user in
            guard let strongSelf = self, let currentUser = UserStore.shared.user.value else { return }
            currentUser.tokens = user.tokens
            UserStore.shared.user.accept(currentUser)
            strongSelf.inProgress.accept(false)
            strongSelf.sendEvent()
        })
    }
    
    private func sendEvent() {
        guard let user = UserStore.shared.user.value else {
            return
        }
        profileApi?.changeStatus(status: user.state.rawValue, userId: user._id, buttonId: "")
            .subscribe()
            .disposed(by: disposeBag)
    }
}

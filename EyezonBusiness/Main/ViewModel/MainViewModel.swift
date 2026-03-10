//
//  MainViewModel.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 12/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation
import RxCocoa
import RxSwift

let ChangeStatusFromAlert = NSNotification.Name(rawValue: "ChangeStatusFromAlert")

class MainViewModel {
    
    private var _errors = BehaviorRelay<HTTPSService.API?>.init(value: nil)
    private var _stateUpdated = BehaviorRelay<Void>.init(value: ())
    private var _statusFetched = BehaviorRelay<Bool>.init(value: false)
    private var profileApi: ProfileApiProtocol = ProfileApi.shared
    private let disposeBag = DisposeBag()
    
    public var errors: Observable<HTTPSService.API>
    public var stateUpdated: Observable<Void>
    public var statusValueObservable: Observable<Bool>

    init() {
        stateUpdated = _stateUpdated.asObservable().share(replay: 1)
        statusValueObservable = _statusFetched.asObservable().skip(1)
        errors = _errors
            .asObservable()
            .flatMap({ (err) -> Observable<HTTPSService.API> in
                guard let _err = err else {
                    return Observable.empty()
                }
                return Observable.just(_err)
            })
            .share(replay: 1)
        checkToken()
    }
    
    func changeButtonState(to state: UserState) {
        guard let user = UserStore.shared.user.value else {
            return
        }
        profileApi.switchState(userId: user._id, state: state, isLogOut: false, accessToken: nil)
            .do(onError: { [weak self] error in
                guard let strongSelf = self else { return }
                strongSelf._errors.accept(error as? HTTPSService.API)
            })
            .do(onCompleted: { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf._stateUpdated.accept(())
                strongSelf.sendEvent()
            })
            .subscribe()
            .disposed(by: disposeBag)
    }
    
    private func checkToken() {
        guard let user = UserStore.shared.user.value else {
            return
        }
        profileApi.getRepoints(userId: user._id)
            .subscribe()
            .disposed(by: disposeBag)
    }
    
    func updateLocale() {
        guard let locale = Locale.current.languageCode,
              let userId = UserStore.shared.user.value?._id else {
            return
        }
        profileApi.updateUserWorkingHours(
            userId: userId,
            workingHours: nil,
            answerTemplates: nil,
            locale: locale
        )
        .subscribe()
        .disposed(by: disposeBag)
    }
    
    func checkStatus() {
        guard let user = UserStore.shared.user.value else {
            return
        }
        profileApi.getUser(userId: user._id)
            .do(onSuccess: { [weak self] user in
                guard let strongSelf = self, let oldUser = UserStore.shared.user.value else {
                    return
                }
                oldUser.state = user.state
                UserStore.shared.user.accept(oldUser)
                strongSelf._statusFetched.accept(user.state == .Active)
            })
            .subscribe()
            .disposed(by: disposeBag)
    }
    
    private func sendEvent() {
        guard let user = UserStore.shared.user.value else {
            return
        }
        profileApi.changeStatus(status: user.state.rawValue, userId: user._id, buttonId: "")
            .subscribe()
            .disposed(by: disposeBag)
    }
}

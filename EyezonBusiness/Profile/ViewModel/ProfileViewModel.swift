//
//  ProfileViewModel.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 15/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation
import RxSwift
import RxRelay

class ProfileViewModel {
    private var _errors = BehaviorRelay<HTTPSService.API?>.init(value: nil)
    private var _repoints = BehaviorRelay<String>.init(value: "")
    public var repoints: Observable<String>
    private var profileApi = ProfileApi.shared
    private var disposeBag = DisposeBag()
    var errors: Observable<HTTPSService.API>
    
    init() {
        repoints = _repoints.asObservable().share(replay: 1)
        errors = _errors
            .asObservable()
            .flatMap({ (err) -> Observable<HTTPSService.API> in
                guard let _err = err else {
                    return Observable.empty()
                }
                return Observable.just(_err)
            })
            .share(replay: 1)
        getRepoints()
        NotificationCenter.default.addObserver(forName: ItemInStoreWasBuyed, object: nil, queue: nil) { [weak self] (_) in
            guard let `self` = self else {
                return
            }
            self.getRepoints()
        }
    }
    
    func getRepoints() {
        guard let userId = UserStore.shared.user.value?._id else {
            return
        }
        profileApi.getRepoints(userId: userId).asObservable()
            .do(onError: { [weak self] error in
                guard let `self` = self else {
                    return
                }
                self._errors.accept(error as? HTTPSService.API)
            })
                .bind(to: _repoints)
                .disposed(by: disposeBag)
                }
}

//
//  StoreHoursViewModel.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 14.06.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

class StoreHoursViewModel {
    enum WorkingHoursType {
        case sunday
        case saturday
        case weekdays
    }
    private var _errors = BehaviorRelay<HTTPSService.API?>.init(value: nil)
    public var errors: Observable<HTTPSService.API>
    private let disposeBag = DisposeBag()
    private let profileApi = ProfileApi.shared
    private var _workingHoursEvents = BehaviorRelay<Void?>.init(value: nil)
    public var workingHoursEvents: Observable<Void>
    
    init() {
        workingHoursEvents = _workingHoursEvents
            .asObservable()
            .flatMap({ (err) -> Observable<Void> in
                guard let _err = err else {
                    return Observable.empty()
                }
                return Observable.just(_err)
            })
            .share(replay: 1)
        errors = _errors
            .asObservable()
            .flatMap({ (err) -> Observable<HTTPSService.API> in
                guard let _err = err else {
                    return Observable.empty()
                }
                return Observable.just(_err)
            })
            .share(replay: 1)
    }
    
    func updateWorkingHours(type: WorkingHoursType, from: String?, to: String?) {
        guard let user = UserStore.shared.user.value else {
            return
        }
        let workingHours = user.workingHours ?? WorkingHours()
        let hours = WorkingItem(from: from, to: to)
        switch type {
        case .sunday:
            workingHours.sunday = hours
        case .saturday:
            workingHours.saturday = hours
        case .weekdays:
            workingHours.weekdays = hours
        }
        
        workingHours.timeZone = TimeZone.current.timeZoneOffsetInHours()
        
        profileApi.updateUserWorkingHours(userId: user._id, workingHours: workingHours)
            .observe(on: MainScheduler.asyncInstance)
            .do(onError: { [weak self] error in
                guard let strongSelf = self else { return }
                strongSelf._errors.accept(error as? HTTPSService.API)
            })
                .do(onCompleted: { [weak self] in
                    guard let strongSelf = self else { return }
                    strongSelf._workingHoursEvents.accept(())
                })
                    .subscribe()
                    .disposed(by: disposeBag)
                    }
}

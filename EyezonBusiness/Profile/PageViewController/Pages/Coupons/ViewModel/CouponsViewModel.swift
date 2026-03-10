//
//  CouponsViewModel.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 19/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation
import RxCocoa
import RxSwift
import RxDataSources

class CouponsViewModel {
    private var _coupons = BehaviorRelay<[AnimatableSectionModel<String, CouponsCellModel>]>.init(value: [])
    private var _errors = BehaviorRelay<HTTPSService.API?>.init(value: nil)
    public var coupons: Observable<[AnimatableSectionModel<String, CouponsCellModel>]>
    public var errors: Observable<HTTPSService.API>
    private var profileApi: ProfileApiProtocol = ProfileApi.shared
    private let disposeBag = DisposeBag()
    
    init() {
        coupons = _coupons.asObservable().share(replay: 1)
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
    
    func loadData(delay: RxTimeInterval) {
        guard let userId = UserStore.shared.user.value?._id else {
            return
        }
        profileApi.getCoupons(userId: userId)
            .delay(delay, scheduler: MainScheduler.asyncInstance)
            .asObservable()
            .catchAndReturn([])
            .map({ (couponItems) -> [AnimatableSectionModel<String, CouponsCellModel>] in
                [
                    AnimatableSectionModel(model: "", items: couponItems.sorted(by: { (couponItem, couponItem1) -> Bool in
                        guard let coupon = couponItem.coupon, let coupon1 = couponItem1.coupon else {
                            return false
                        }
                        return coupon.updatedAtAsDate() == coupon1.updatedAtAsDate()
                    }).reversed().map { (couponItem: CouponItem) -> CouponsCellModel in
                        couponItem.toCouponsCellModel()
                    })
                ]
            })
            .bind(to: _coupons)
            .disposed(by: disposeBag)
    }
    
    func requestCoupon(couponItemId: String) {
        guard let userId = UserStore.shared.user.value?._id else {
            return
        }
        profileApi.requestCoupon(userId: userId, couponItemId: couponItemId)
            .do(onError: { [weak self] error in
                guard let strongSelf = self else { return }
                strongSelf._errors.accept(error as? HTTPSService.API)
            },
            onCompleted: {
                self.loadData(delay: .milliseconds(300))
            })
            .subscribe()
            .disposed(by: disposeBag)
    }
}

extension CouponItem {
    func toCouponsCellModel() -> CouponsCellModel {
        return CouponsCellModel(coupon: self)
    }
}

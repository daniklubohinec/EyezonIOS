//
//  StoreViewModel.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 19/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation
import RxCocoa
import RxSwift
import RxDataSources

let ItemInStoreWasBuyed = NSNotification.Name(rawValue: "ItemInStoreWasBuyed")

class StoreViewModel {
    private var _items = BehaviorRelay<[AnimatableSectionModel<String, StoreCellModel>]>.init(value: [])
    private var _errors = BehaviorRelay<HTTPSService.API?>.init(value: nil)
    public var items: Observable<[AnimatableSectionModel<String, StoreCellModel>]>
    public var errors: Observable<HTTPSService.API>
    private var profileApi: ProfileApiProtocol = ProfileApi.shared
    private let disposeBag = DisposeBag()
    
    init() {
        items = _items.asObservable().share(replay: 1)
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
        profileApi.getMarket(userId: userId)
            .delay(delay, scheduler: MainScheduler.asyncInstance)
            .asObservable()
            .catchAndReturn([])
            .map({ (marketItem) -> [AnimatableSectionModel<String, StoreCellModel>] in
                [
                    AnimatableSectionModel(model: "", items: marketItem.sorted(by: { (marketItem, marketItem1) -> Bool in
                        return marketItem.updatedAtAsDate() == marketItem1.updatedAtAsDate()
                    }).reversed().map({ $0.toStoreCellModel() }))
                ]
            })
            .bind(to: _items)
            .disposed(by: disposeBag)
    }
    
    func buy(marketItemId: String) {
        guard let userId = UserStore.shared.user.value?._id else {
            return
        }
        profileApi.buyCouponInMarket(userId: userId, marketItemId: marketItemId)
            .do(onError: { [weak self] error in
                guard let strongSelf = self else { return }
                strongSelf._errors.accept(error as? HTTPSService.API)
            },
            onCompleted: {
                NotificationCenter.default.post(name: ItemInStoreWasBuyed, object: nil)
                self.loadData(delay: .milliseconds(300))
            })
            .subscribe()
            .disposed(by: disposeBag)
    }
}

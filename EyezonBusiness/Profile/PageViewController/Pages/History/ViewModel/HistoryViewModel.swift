//
//  HistoryViewModel.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 19/07/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation
import RxCocoa
import RxSwift
import RxDataSources

class HistoryViewModel {
    
    private var _transactions = BehaviorRelay<[AnimatableSectionModel<String, HistoryCellModel>]>.init(value: [])
    private var _errors = BehaviorRelay<HTTPSService.API?>.init(value: nil)
    public var transactions: Observable<[AnimatableSectionModel<String, HistoryCellModel>]>
    public var errors: Observable<HTTPSService.API>
    private var profileApi: ProfileApiProtocol = ProfileApi.shared
    private let disposeBag = DisposeBag()
    
    init() {
        transactions = _transactions.asObservable().share(replay: 1)
        errors = _errors
            .asObservable()
            .flatMap({ (err) -> Observable<HTTPSService.API> in
                guard let _err = err else {
                    return Observable.empty()
                }
                return Observable.just(_err)
            })
            .share(replay: 1)
        loadData()
    }
    
    func loadData() {
        guard let userId = UserStore.shared.user.value?._id else {
            return
        }
        profileApi.getTransactions(userId: userId)
            .asObservable()
            .catchAndReturn([])
            .map({ (transactions) -> [AnimatableSectionModel<String, HistoryCellModel>] in
                [
                    AnimatableSectionModel(model: "", items: transactions.sorted(by: { (transaction, transaction1) -> Bool in
                        return transaction.updatedAtAsDate() > transaction1.updatedAtAsDate()
                    }).map { (transaction: Transaction) -> HistoryCellModel in
                        transaction.toHistoryCellModel()
                    })
                ]
            })
            .bind(to: _transactions)
            .disposed(by: disposeBag)
    }
}

extension Transaction {
    func toHistoryCellModel() -> HistoryCellModel {
        switch transactionType {
        case .incoming:
            return HistoryCellModel.incomingTransaction(self)
        case .outcoming:
            return HistoryCellModel.outcomingTransaction(self)
        }
    }
}

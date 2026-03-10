//
//  AddSkuViewModel.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 06.09.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation
import RxSwift
import RxRelay

final class AddSkuViewModel {

    /// Nested types
    enum AddSkuEvent {
        case skuEntered(String)
        case itemNotFound
        case success
    }
    
    // MARK: - Private properties
    
    private var eventRelay: BehaviorRelay<AddSkuEvent?> = .init(value: nil)
    private var skuNumber = ""
    private let sessionId: Int
    private let streamId: Int
    private var buttonId: Int
    private var linkId: Int
    private let disposeBag = DisposeBag()
    
    // MARK: - Public properties
    
    var eventObservable: Observable<AddSkuEvent> {
        eventRelay.compactMap({ $0 }).asObservable()
    }
    
    // MARK: - Lifecycle

    init(
        sessionId: Int,
        streamId: Int,
        buttonId: Int,
        linkId: Int
    ) {
        self.sessionId = sessionId
        self.streamId = streamId
        self.buttonId = buttonId
        self.linkId = linkId
    }
    
    // MARK: - Public methods
    
    func setSkuNumber(_ value: String) {
        skuNumber = value
        eventRelay.accept(.skuEntered(value))
    }
    
    func suggestBuy() {
        guard !skuNumber.isEmpty else {
            return
        }
        let payload = PutInCartSKUPayload(
            sessionId: sessionId,
            streamId: streamId,
            sku: skuNumber,
            putInCartStatus: .requested
        )
        Socket.shared.emitWithoutAck(payload: payload, completion: { [weak self] in
            self?.sendAnalytics()
            DispatchQueue.main.async {
                self?.eventRelay.accept(.success)
            }
        })
    }
    
    private func sendAnalytics() {
        if WidgetVersionManager.shared.isNewWidget {
            guard let userId = UserStore.shared.user.value?.id else {
                return
            }
            ButtonNetwork.shared.emitStreamEvent(
                request: StreamStatisticsRequest(
                    type: "PUT_IN_CART_REQUESTED",
                    params: StreamStatisticsParamsRequest(
                        sessionId: sessionId,
                        streamId: streamId,
                        buttonId: buttonId,
                        linkId: linkId,
                        userId: userId
                    )
                )
            )
            .subscribe()
            .disposed(by: disposeBag)
        }
    }
}

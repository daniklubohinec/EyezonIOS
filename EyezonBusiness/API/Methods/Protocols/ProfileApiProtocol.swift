//
//  Profile.swift
//  EyezonBusiness
//
//  Created by  MoreBlood on 8/6/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation
import RxSwift

struct GetDialogsResponse: Codable, SessionsResponseProtocol {
    var data: [Dialog]
    
    var total: Int = 0
    var count: Int = 0
    var pageCount: Int = 0
    var page: Int = 0
        
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        data = try container.decode([Dialog].self)
    }
}

protocol ProfileApiProtocol {
    func getDialogs(userId: String, type: DialogType?, limit: Int, offset: Int, page: Int) -> Single<SessionsResponseProtocol>?
    func acceptDialog(dialogId: String, workerId: String) -> Completable
    func getUser(userId: String) -> Single<User>
    func updateUserWorkingHours(userId: String, workingHours: WorkingHours?, answerTemplates: [TemplateReply]?, locale: String?) -> Completable
    func getMessages(dialogId: String) -> Single<[Message]>
    func deleteDialog(dialogId: String) -> Completable
    func switchState(userId: String, state: UserState, isLogOut: Bool, accessToken: String?) -> Completable
    func getTransactions(userId: String) -> Single<[Transaction]>
    func getCoupons(userId: String) -> Single<[CouponItem]>
    func requestCoupon(userId: String, couponItemId: String) -> Completable
    func getMarket(userId: String) -> Single<[MarketItem]>
    func buyCouponInMarket(userId: String, marketItemId: String) -> Completable
    func getHistory(userId: String, limit: Int, offset: Int) -> Single<GetDialogsResponse>?
    func getRepoints(userId: String) -> Single<String>
    func getDialog(dialogId: String) -> Single<Dialog>
    func putInCart(dialogId: String, workerId: String, buttonId: String) -> Single<Dialog>
    func streamStarted(
        dialogId: String,
        workerId: String,
        buttonId: String,
        streamId: Int?,
        streamRecordingUrl: String?,
        subtitleText: String?
    ) -> Completable
    func appointmentStreamerShowed(dialogId: String, workerId: String, buttonId: String, appointDate: String) -> Completable
    func updateUserTemplatesStatus(userId: String, templatesEnabled: Bool) -> Completable
    func changeStatus(status: String, userId: String, buttonId: String) -> Completable
}

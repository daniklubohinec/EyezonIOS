//
//  ProfileApi.swift
//  EyezonBusiness
//
//  Created by  MoreBlood on 8/6/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation
import RxSwift
import SwiftyJSON
import Alamofire

//swiftlint:disable type_body_length
class ProfileApi: ProfileApiProtocol {
    
    public static let shared = ProfileApi()
    func getDialogs(userId: String, type: DialogType?, limit: Int, offset: Int, page: Int = 1) -> Single<SessionsResponseProtocol>? {
        if WidgetVersionManager.shared.isNewWidget {
            var page = page
            if page == 0 {
                page = 1
            }
            return SessionsNetwork.shared.getSessions(userId: userId, type: type, limit: limit, offset: offset, page: page)
        }
        guard let token = try? HTTPSService.shared.GetToken() else {
            return nil
        }
        var headers: HTTPHeaders = ["authorization": "Bearer \(String(describing: token))"]
        var sourseURLString = "\(BASE_HOST)/v2/users/\(userId)/dialogs"
        if let type = type {
            if type == .Rejected {
                sourseURLString = "\(BASE_HOST)/v2/users/\(userId)/dialogs?type=history"
            } else {
                sourseURLString = "\(BASE_HOST)/v2/users/\(userId)/dialogs?type=\(type.rawValue.lowercased())"
            }
            sourseURLString.append("&limit=\(limit)&offset=\(offset)")
        }
        print("REQUEST WITH TYPE \(type?.rawValue ?? "")")
        return Single<SessionsResponseProtocol>.create { single in
            HTTPSService.shared.GetJSON(method: .get,
                                        sourceStringURL: sourseURLString,
                                        header: headers,
                                        encoding: URLEncoding.httpBody,
                                        shouldRefreshToken: type == .Active
            ).subscribe({ (res) in
                switch res {
                case .success(let json):
                    do {
                        let items = try JSONDecoder().decode(GetDialogsResponse.self, from: try json.rawData())
                        single(.success(items))
                    } catch let error {
                        single(.failure(error))
                    }
                case .failure(let error):
                    single(.failure(error))
                }
            })
        }
    }
    
    func deleteDialog(dialogId: String) -> Completable {
        return Completable.create { completable in
            HTTPSService.shared.GetJSON(method: .delete, sourceStringURL: "\(BASE_HOST)/dialog/\(dialogId)")
                .subscribe({ (res) in
                    switch res {
                    case .success:
                        completable(.completed)
                    case .failure(let error):
                        completable(.error(error))
                    }
                })
        }
    }
    
    func acceptDialog(dialogId: String, workerId: String) -> Completable {
        if WidgetVersionManager.shared.isNewWidget {
            return .empty()
        }
        return Completable.create { completable in
            HTTPSService.shared.GetResponse(method: .put, sourceStringURL: "\(BASE_HOST)/dialog/\(dialogId)/accept/\(workerId)")
                .subscribe({ (res) in
                    switch res {
                    case .success:
                        completable(.completed)
                    case .failure(let error):
                        completable(.error(error))
                    }
                })
        }
    }
    
    func getUser(userId: String) -> Single<User> {
        if WidgetVersionManager.shared.isNewWidget {
            return ProfileNetwork.shared.getUser(userId: Int(userId)!)
        }
        return Single<User>.create { single in
            HTTPSService.shared.GetJSON(method: .put, sourceStringURL: "\(BASE_HOST)/user/\(userId)")
                .subscribe({ (res) in
                    switch res {
                    case .success(let json):
                        do {
                            let item = try JSONDecoder().decode(User.self, from: try json.rawData())
                            single(.success(item))
                        } catch let error {
                            single(.failure(error))
                        }
                    case .failure(let error):
                        single(.failure(error))
                    }
                })
        }
    }
    
    func updateUserWorkingHours(userId: String, workingHours: WorkingHours? = nil, answerTemplates: [TemplateReply]? = nil, locale: String? = nil) -> Completable {
        var json = JSON()
        if let hours = workingHours {
            do {
                let body = WorkingHoursBody(workingHours: hours)
                let hoursJSONData = try JSONEncoder().encode(body)
                json = try JSON.init(data: hoursJSONData)
            } catch let error {
                return Completable.error(error)
            }
        } else if let templates = answerTemplates {
            if WidgetVersionManager.shared.isNewWidget {
                return ProfileNetwork.shared.updateAnswerTemplates(userId: userId, templates: templates)
            }
            do {
                let body = AnswerTemplatesBody(answerTemplates: templates)
                let hoursJSONData = try JSONEncoder().encode(body)
                json = try JSON.init(data: hoursJSONData)
            } catch let error {
                return Completable.error(error)
            }
        } else if let locale = locale {
            json = JSON(dictionaryLiteral: ("localization", locale))
        }
        return Completable.create { (completable) in
            HTTPSService.shared.GetJSON(method: .put,
                                        sourceStringURL: "\(BASE_HOST)/user/\(userId)", parameters: json.dictionaryObject)
            .subscribe({ (res) in
                switch res {
                case .success(let json):
                    do {
                        let item = try JSONDecoder().decode(User.self, from: try json.rawData())
                        let user = UserStore.shared.user.value
                        user?.workingHours = item.workingHours
                        user?.answerTemplates = item.answerTemplates
                        UserDefaults.standard.set(try? JSONEncoder().encode(user), forKey: "user")
                        UserStore.shared.user.accept(user)
                        completable(.completed)
                    } catch let error {
                        completable(.error(error))
                    }
                case .failure(let error):
                    completable(.error(error))
                }
            })
        }
    }
    
    func getMessages(dialogId: String) -> Single<[Message]> {
        if WidgetVersionManager.shared.isNewWidget {
            return MessagesNetwork.shared.getMessages(sessionId: Int(dialogId)!)
        }
        return Single<[Message]>.create { single in
            HTTPSService.shared.GetJSON(method: .post, sourceStringURL: "\(BASE_HOST)/dialog/\(dialogId)/messages")
                .subscribe({ (res) in
                    switch res {
                    case .success(let json):
                        do {
                            let items = try JSONDecoder().decode(MessagesResponse.self, from: try json.rawData())
                            single(.success(items.data))
                        } catch let error {
                            single(.failure(error))
                        }
                    case .failure(let error):
                        single(.failure(error))
                    }
                })
        }
    }
    
    func switchState(userId: String, state: UserState, isLogOut: Bool = false, accessToken: String? = nil) -> Completable {
        if WidgetVersionManager.shared.isNewWidget {
            return ProfileNetwork.shared.updateState(userId: userId, state: state)
        }
        let body = StateBody(state: state.rawValue)
        var json: JSON = JSON()
        do {
            let jsonData = try JSONEncoder().encode(body)
            json = try JSON.init(data: jsonData)
        } catch let error {
            return Completable.error(error)
        }
        var header: HTTPHeaders = [:]
        if let accessToken = accessToken {
            header["authorization"] = "Bearer \(accessToken)"
            header["content-type"] = "application/json"
            header["accept"] = "application/json"
        }
        
        return Completable.create { completable in
            HTTPSService.shared.GetJSON(method: .post, sourceStringURL: "\(BASE_HOST)/user/\(userId)/switch", header: header, parameters: json.dictionaryObject)
                .do(onSuccess: { json in
                    do {
                        let user = try JSONDecoder().decode(User.self, from: try json.rawData())
                        user.tokens = UserStore.shared.user.value?.tokens
                        if !isLogOut {
                            UserStore.shared.user.accept(user)
                        }
                    } catch let error {
                        print(error)
                        return
                    }
                })
                .asCompletable()
                .subscribe { (res) in
                    switch res {
                    case .completed:
                        completable(.completed)
                    case .error(let error):
                        completable(.error(error))
                    }
                }
        }
    }
    
    func getTransactions(userId: String) -> Single<[Transaction]> {
        if WidgetVersionManager.shared.isNewWidget {
            return .just([])
        }
        return Single<[Transaction]>.create { (single) in
            HTTPSService.shared.GetJSON(sourceStringURL: "\(BASE_HOST)/user/\(userId)/transactions")
                .subscribe({ (result) in
                    switch result {
                    case .success(let json):
                        do {
                            let items = try JSONDecoder().decode(TransactionsBody.self, from: try json.rawData())
                            single(.success(items.transactions))
                        } catch let error {
                            single(.failure(error))
                        }
                    case .failure(let error):
                        single(.failure(error))
                    }
                })
        }
    }
    
    func getCoupons(userId: String) -> Single<[CouponItem]> {
        return Single<[CouponItem]>.create { (single) in
            HTTPSService.shared.GetJSON(sourceStringURL: "\(BASE_HOST)/user/\(userId)/coupons")
                .subscribe({ (result) in
                    switch result {
                    case .success(let json):
                        do {
                            let items = try JSONDecoder().decode(CouponsBody.self, from: try json.rawData())
                            single(.success(items.coupons))
                        } catch let error {
                            single(.failure(error))
                        }
                    case .failure(let error):
                        single(.failure(error))
                    }
                })
        }
    }
    
    func requestCoupon(userId: String, couponItemId: String) -> Completable {
        return Completable.create { completable in
            HTTPSService.shared.GetJSON(method: .post, sourceStringURL: "\(BASE_HOST)/user/\(userId)/request/\(couponItemId)")
                .asCompletable()
                .subscribe { result in
                    switch result {
                    case .completed:
                        completable(.completed)
                    case .error(let error):
                        completable(.error(error))
                    }
                }
        }
    }
    
    func getMarket(userId: String) -> Single<[MarketItem]> {
        return Single<[MarketItem]>.create { (single) in
            HTTPSService.shared.GetJSON(sourceStringURL: "\(BASE_HOST)/user/\(userId)/market")
                .subscribe({ (result) in
                    switch result {
                    case .success(let json):
                        do {
                            let items = try JSONDecoder().decode(MarketBody.self, from: try json.rawData())
                            single(.success(items.coupons))
                        } catch let error {
                            single(.failure(error))
                        }
                    case .failure(let error):
                        single(.failure(error))
                    }
                })
        }
    }
    
    func buyCouponInMarket(userId: String, marketItemId: String) -> Completable {
        return Completable.create { completable in
            HTTPSService.shared.GetJSON(method: .post, sourceStringURL: "\(BASE_HOST)/user/\(userId)/buy/\(marketItemId)")
                .asCompletable()
                .subscribe { result in
                    switch result {
                    case .completed:
                        completable(.completed)
                    case .error(let error):
                        completable(.error(error))
                    }
                }
        }
    }
    
    func getHistory(userId: String, limit: Int, offset: Int) -> Single<GetDialogsResponse>? {
        guard let token = try? HTTPSService.shared.GetToken() else {
            return nil
        }
        let headers: HTTPHeaders = ["Content-Type": "application/x-www-form-urlencoded",
                                    "authorization": "Bearer \(String(describing: token))"]
        let params: Parameters = ["limit": limit, "offset": offset, "sort": "-updateAt"]
        return Single<GetDialogsResponse>.create { (single) in
            HTTPSService.shared.GetJSON(method: .post,
                                        sourceStringURL: "\(BASE_HOST)/user/\(userId)/dialogs/history",
                                        header: headers,
                                        parameters: params, encoding: URLEncoding.httpBody)
            .subscribe { (res) in
                switch res {
                case .success(let json):
                    do {
                        let items = try JSONDecoder().decode(GetDialogsResponse.self, from: try json.rawData())
                        single(.success(items))
                    } catch let error {
                        single(.failure(error))
                    }
                case .failure(let error):
                    single(.failure(error))
                }
            }
        }
    }
    
    func getRepoints(userId: String) -> Single<String> {
        if WidgetVersionManager.shared.isNewWidget {
            return .just("")
        }
        return Single<String>.create { (single) in
            HTTPSService.shared.GetJSON(sourceStringURL: "\(BASE_HOST)/user/\(userId)/repoints").subscribe { (res) in
                switch res {
                case .success(let json):
                    guard let repointsNumber = json["repoints"].number else {
                        return
                    }
                    single(.success(repointsNumber.stringValue))
                case .failure(let error):
                    single(.failure(error))
                }
            }
        }
    }
    
    func getDialog(dialogId: String) -> Single<Dialog> {
        if WidgetVersionManager.shared.isNewWidget {
            return SessionsNetwork.shared.getSession(sessionId: dialogId)
        }
        return Single<Dialog>.create { (single) in
            HTTPSService.shared.GetJSON(sourceStringURL: "\(BASE_HOST)/dialog/\(dialogId)").subscribe { (res) in
                switch res {
                case .success(let json):
                    do {
                        let dialog = try JSONDecoder().decode(Dialog.self, from: try json.rawData())
                        single(.success(dialog))
                    } catch let error {
                        single(.failure(error))
                    }
                case .failure(let error):
                    single(.failure(error))
                }
            }
        }
    }
    
    func putInCart(dialogId: String, workerId: String, buttonId: String) -> Single<Dialog> {
        if WidgetVersionManager.shared.isNewWidget {
            return Single<Dialog>.create(subscribe: { $0(.success(Dialog())); return SingleAssignmentDisposable() })
        }
        var headers: HTTPHeaders = [:]
        if headers.count == 0 {
            do {
                headers = ["authorization": "Bearer \(String(describing: try HTTPSService.shared.GetToken()))"]
            } catch API.Token(let message) {
                print(message)
            } catch {
                print("error")
            }
        }
        let payload = ["dialogId": dialogId, "workerId": workerId]
        let params: [String: Any] = ["params": payload, "eventType": "STREAMER_PUT_IN_CART_SENT"]
        return Single<Dialog>.create { single in
            HTTPSService.shared.GetJSON(
                method: .post,
                sourceStringURL: "\(BASE_HOST)/button/\(buttonId)/event",
                header: headers,
                parameters: params
            ).subscribe { result in
                switch result {
                case .success(let json):
                    do {
                        let dialog = try JSONDecoder().decode(Dialog.self, from: try json.rawData())
                        single(.success(dialog))
                    } catch let error {
                        single(.failure(error))
                    }
                case .failure(let error):
                    single(.failure(error))
                }
            }
        }
    }
    
    func streamStarted(
        dialogId: String,
        workerId: String,
        buttonId: String,
        streamId: Int?,
        streamRecordingUrl: String?,
        subtitleText: String?
    ) -> Completable {
        if WidgetVersionManager.shared.isNewWidget {
            var type = ButtonAnalyticEvents.STREAM_STARTED
            if subtitleText != nil {
                type = ButtonAnalyticEvents.SUBTITLES_SENT
            }
            let sessionId = Int(dialogId)
            return ButtonNetwork.shared.emitStreamEvent(
                request: StreamStatisticsRequest(
                    type: type.rawValue,
                    params: StreamStatisticsParamsRequest(
                        sessionId: sessionId,
                        streamId: streamId,
                        streamRecordingUrl: streamRecordingUrl,
                        subtitleText: subtitleText
                    )
                )
            )
        }
        var headers: HTTPHeaders = [:]
        if headers.count == 0 {
            do {
                headers = ["authorization": "Bearer \(String(describing: try HTTPSService.shared.GetToken()))"]
            } catch API.Token(let message) {
                print(message)
            } catch {
                print("error")
            }
        }
        let payload = ["dialogId": dialogId, "workerId": workerId]
        let params: [String: Any] = ["params": payload, "eventType": "STREAM_STARTED"]
        return Completable.create { compeltable in
            HTTPSService.shared.GetJSON(
                method: .post,
                sourceStringURL: "\(BASE_HOST)/button/\(buttonId)/event",
                header: headers,
                parameters: params
            ).subscribe { result in
                switch result {
                case .success( _):
                    compeltable(.completed)
                case .failure(let error):
                    compeltable(.error(error))
                }
            }
        }
    }
    
    func appointmentStreamerShowed(
        dialogId: String,
        workerId: String,
        buttonId: String,
        appointDate: String
    ) -> Completable {
        if WidgetVersionManager.shared.isNewWidget {
            return .empty()
        }
        var headers: HTTPHeaders = [:]
        if headers.count == 0 {
            do {
                headers = ["authorization": "Bearer \(String(describing: try HTTPSService.shared.GetToken()))"]
            } catch API.Token(let message) {
                print(message)
            } catch {
                print("error")
            }
        }
        let payload = ["dialogId": dialogId, "streamerId": workerId, "appointmentDate": appointDate]
        let params: [String: Any] = ["params": payload, "eventType": "APPOINTMENT_STREAMER_SHOWED_UP"]
        return Completable.create { compeltable in
            HTTPSService.shared.GetJSON(
                method: .post,
                sourceStringURL: "\(BASE_HOST)/button/\(buttonId)/event",
                header: headers,
                parameters: params
            ).subscribe { result in
                switch result {
                case .success( _):
                    compeltable(.completed)
                case .failure(let error):
                    compeltable(.error(error))
                }
            }
        }
    }
    
    func updateUserTemplatesStatus(userId: String, templatesEnabled: Bool) -> Completable {
        if WidgetVersionManager.shared.isNewWidget {
            return ProfileNetwork.shared.updateAnswerTemplatesStatus(userId: userId, enabled: templatesEnabled)
        }
        let json = ["answerTemplatesEnabled": templatesEnabled]
        return Completable.create { (completable) in
            HTTPSService.shared.GetJSON(method: .put,
                                        sourceStringURL: "\(BASE_HOST)/user/\(userId)", parameters: json)
            .subscribe({ (res) in
                switch res {
                case .success(let json):
                    do {
                        let item = try JSONDecoder().decode(User.self, from: try json.rawData())
                        let user = UserStore.shared.user.value
                        user?.answerTemplatesEnabled = item.answerTemplatesEnabled
                        UserDefaults.standard.set(try? JSONEncoder().encode(user), forKey: "user")
                        UserStore.shared.user.accept(user)
                        completable(.completed)
                    } catch let error {
                        completable(.error(error))
                    }
                case .failure(let error):
                    completable(.error(error))
                }
            })
        }
    }
    
    func changeStatus(
        status: String,
        userId: String,
        buttonId: String
    ) -> Completable {
        if WidgetVersionManager.shared.isNewWidget {
            return ButtonNetwork.shared.emitButtonEvent(
                request: StatisticEventRequest(
                    type: "STATUS_CHANGED",
                    params: StatisticEventParams(sessionId: nil, userState: status, userId: Int(userId))
                )
            )
        }
        guard let token = try? HTTPSService.shared.GetToken() else {
            return .empty()
        }
        var headers: HTTPHeaders = [:]
        if headers.count == 0 {
            headers = ["authorization": "Bearer \(token)"]
        }
        let payload = ["status": status, "userId": userId]
        let params: [String: Any] = ["params": payload, "eventType": "STATUS_CHANGED"]
        return Completable.create { compeltable in
            HTTPSService.shared.GetJSON(
                method: .post,
                sourceStringURL: "\(BASE_HOST)/event",
                header: headers,
                parameters: params
            ).subscribe { result in
                switch result {
                case .success:
                    compeltable(.completed)
                case .failure(let error):
                    compeltable(.error(error))
                }
            }
        }
    }
}

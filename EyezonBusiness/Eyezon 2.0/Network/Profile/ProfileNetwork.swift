//
//  ProfileNetwork.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 19.08.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation
import RxSwift
import Alamofire
import RxAlamofire
import SwiftyJSON

final class ProfileNetwork: BaseNetwork {
    static let shared = ProfileNetwork()
    
    private enum Methods: String {
        case getUser = "rest/users"
        case logout = "auth/logout"
        
        static func updateState(id: String) -> String {
            return "rest/users/streamers/\(id)/state"
        }
        
        static func updateToken(id: String) -> String {
            return "rest/users/\(id)/push-token"
        }
        
        static func updateLocale(id: String) -> String {
            return "rest/users/streamers/\(id)"
        }
        
        static func updateAnswerTemplatesStatus(id: String) -> String {
            return "rest/users/streamers/\(id)"
        }
    }
    
    private lazy var localTimeZoneFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "ZZZZZ"
        return formatter
    }()
    
    private let disposeBag = DisposeBag()
    let pushRequestDisposeBag = DisposeBag()

    func getUser(
        userId: Int
    ) -> Single<User> {
        let headers = self.headers
        return Single<User>.create { single in
            HTTPSService.shared.GetJSON(
                method: .get,
                sourceStringURL: "\(apiUrl)/\(Methods.getUser.rawValue)/\(userId)",
                header: headers
            )
            .subscribe { res in
                switch res {
                case .success(let json):
                    do {
                        let user = try JSONDecoder().decode(User.self, from: try json.rawData())
                        UserStore.shared.user.accept(user)
                        single(.success(user))
                    } catch let error {
                        single(.failure(error))
                    }
                case .failure(let error):
                    single(.failure(error))
                }
            }
        }
    }
    
    func updateState(
        userId: String,
        state: UserState
    ) -> Completable {
        let headers = self.headers
        return Completable.create { completable in
            HTTPSService.shared.GetJSON(
                method: .patch,
                sourceStringURL: "\(apiUrl)/\(Methods.updateState(id: userId))",
                header: headers,
                parameters: ["state": state.rawValue]
            )
            .asCompletable()
            .subscribe { res in
                switch res {
                case .completed:
                    if let user = UserStore.shared.user.value {
                        user.state = state
                        UserStore.shared.user.accept(user)
                    }
                    completable(.completed)
                case .error(let error):
                    completable(.error(error))
                }
            }
        }
    }
    
    func updateAPNSToken(
        userId: String,
        token: String
    ) -> Completable {
        let headers = self.headers
        let params: [String: Any] = [
            "token": token,
            "type": "APN"
        ]
        return Completable.create { completable in
            HTTPSService.shared.GetResponse(
                method: .post,
                sourceStringURL: "\(apiUrl)/\(Methods.updateToken(id: userId))",
                header: headers,
                parameters: params
            )
            .asCompletable()
            .subscribe { res in
                switch res {
                case .completed:
                    completable(.completed)
                case .error(let error):
                    completable(.error(error))
                }
            }
        }
    }
    
    func updateAnswerTemplatesStatus(
        userId: String,
        enabled: Bool
    ) -> Completable {
        let headers = self.headers
        return Completable.create { completable in
            HTTPSService.shared.GetJSON(
                method: .patch,
                sourceStringURL: "\(apiUrl)/\(Methods.updateAnswerTemplatesStatus(id: userId))",
                header: headers,
                parameters: ["answerTemplatesEnabled": enabled]
            )
            .asCompletable()
            .subscribe { res in
                switch res {
                case .completed:
                    if let user = UserStore.shared.user.value {
                        user.answerTemplatesEnabled = enabled
                        UserStore.shared.user.accept(user)
                    }
                    completable(.completed)
                case .error(let error):
                    completable(.error(error))
                }
            }
        }
    }
    
    func updateAnswerTemplates(
        userId: String,
        templates: [TemplateReply]
    ) -> Completable {
        let headers = self.headers
        
        let body = AnswerTemplatesBody(answerTemplates: templates)
        var parameters: JSON?
        if let jsonData = try? JSONEncoder().encode(body),
           let json = try? JSON(data: jsonData) {
            parameters = json
        }
        guard let parameters else {
            return .never()
        }
        let intId = Int(userId)!
        let getUser = getUser(userId: intId)
        
        let completable: Completable = Completable.create { completable in
            HTTPSService.shared.GetJSON(
                method: .patch,
                sourceStringURL: "\(apiUrl)/\(Methods.updateAnswerTemplatesStatus(id: userId))",
                header: headers,
                parameters: parameters.dictionaryObject,
                encoding: JSONEncoding.default
            )
            .flatMap { _ in
                return getUser
            }
            .asCompletable()
            .subscribe { res in
                switch res {
                case .completed:
                    completable(.completed)
                case .error(let error):
                    completable(.error(error))
                }
            }
        }        
        return completable
    }
    
    func updateLocale() {
        guard let id = UserStore.shared.user.value?._id else {
            return
        }
        let headers = self.headers
        let timeZone = localTimeZoneFormatter.string(from: Date())
        let locale = Locale.current.identifier
        let params = [
            "locale": locale,
            "timeZone": timeZone
        ]
        HTTPSService.shared.GetJSON(
            method: .patch,
            sourceStringURL: "\(apiUrl)/\(Methods.updateLocale(id: id))",
            header: headers,
            parameters: params
        )
        .subscribe()
        .disposed(by: disposeBag)
    }
    
    func logout() -> Completable {
        let headers = self.headers
        return Completable.create { completable in
            RxAlamofire.requestJSON(
                .post,
                URL(string: "\(apiUrl)/\(Methods.logout.rawValue)")!,
                parameters: nil,
                encoding: JSONEncoding.default,
                headers: headers,
                interceptor: nil
            )
            .asSingle()
            .asCompletable()
            .subscribe { res in
                switch res {
                case .completed:
                    completable(.completed)
                case .error(let error):
                    completable(.error(error))
                }
            }
        }
    }
}

//
//  HTTPSService.swift
//  Report
//
//  Created by  MoreBlood on 27.10.2017.
//  Copyright © 2017 ReportTeam. All rights reserved.
//
import Foundation
import RxAlamofire
import RxSwift
import Alamofire
import SwiftyJSON

class HTTPSService {
    static var shared = HTTPSService()
    private var retryCount = 0
    
    var disposeBag = DisposeBag()
    var lastErrorCode: Int = 0
    private static var refreshInvoked = false
    
    enum API: Error, LocalizedError {
        case Error(code: String, type: String, message: String)
        case Token(message: String)
        
        var errorDescription: String? {
            switch self {
            case .Error(code: _, type: _, message: let message):
                return message
            case .Token(message: let message):
                return message
            }
        }
    }
    
    func GetToken() throws -> String {
        guard let token = UserStore.shared.user.value?.tokens?.accessToken else {
            throw API.Token(message: "No token found")
        }
        return token
    }
    
    func GetResponse(method: HTTPMethod = .get, sourceStringURL: String, header: HTTPHeaders = [:], parameters: [String: Any]? = nil) -> Single<Any> {
        var header = header
        if header.count == 0 {
            do {
                header = ["authorization": "Bearer \(String(describing: try HTTPSService.shared.GetToken()))"]
            } catch API.Token(let message) {
                print(message)
            } catch {
                print("error")
            }
        }
        return Single<Any>.create { single -> Disposable in
            URLCache.shared = URLCache(memoryCapacity: 0, diskCapacity: 0, diskPath: nil)
            
            return request(method, sourceStringURL, parameters: parameters, encoding: JSONEncoding.default, headers: header)
                .do(onNext: { request in
#if DEBUG
                    guard let request = request.request else {
                        return
                    }
                    let printableHeaders = (request.allHTTPHeaderFields ?? [:]).map { "\($0) = \($1)" }.joined(separator: "\n")
                    let body = String(data: request.httpBody ?? Data(), encoding: .utf8) ?? "empty"
                    print("---REQUEST---\n\n🌍 URL:\n\(method.rawValue) \(sourceStringURL)\n🤖 Headers:\n\(printableHeaders)\n⚙️ Body:\n\(body)\n")
#endif
                })
                .subscribe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
                    .flatMap({ (data) -> Observable<DataRequest> in
                        return Observable<DataRequest>.create { observer in
                            data.response(completionHandler: { (res) in
#if DEBUG
                                if let data = res.data, let responseString = String(data: data, encoding: .utf8) {
                                    print("---RESPONSE FOR: \(method.rawValue) \(sourceStringURL)\nBODY:\n\(responseString)\n")
                                }
#endif
                                
                                if res.response?.statusCode != nil && res.response?.statusCode != 200 {
                                    if let resData = res.data {
                                        let json = JSON(resData)
                                        observer.onError(API.Error(code: json["code"].stringValue, type: json["type"].stringValue, message: json["message"].stringValue))
                                    }
                                } else if let error = res.error {
                                    observer.onError(error)
                                } else {
                                    observer.onNext(data)
                                }
                            })
                            return Disposables.create()
                        }
                    })
                    .retry(when: { (errorObservable) -> Observable<Error> in
                        return errorObservable
                            .flatMap({ (error) -> Observable<Error> in
                                switch error {
                                case API.Error:
                                    return Observable.error(error)
                                default:
                                    return Observable<Error>.of(error)
                                }
                            })
                            .delay(.seconds(2), scheduler: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
                    })
                    .observe(on: MainScheduler.asyncInstance)
                    .subscribe(onNext: { (data) in
                        single(.success(data))
                    }, onError: { [weak self] (error) in
                        switch error {
                        case API.Error:
                            single(.failure(error))
                        default:
                            if self?.lastErrorCode != error.localizedDescription.hashValue {
                            }
                            self?.lastErrorCode = error.localizedDescription.hashValue
                        }
                    })
                    }
    }
    
    func refreshToken(body: RefreshTokenBody) -> Single<Token> {
        if WidgetVersionManager.shared.isNewWidget {
            return LoginNetwork.shared.refresh()
        }
        var json: JSON = JSON()
        do {
            let jsonData = try JSONEncoder().encode(body)
            json = try JSON.init(data: jsonData)
        } catch let error {
            return Single.error(error)
        }
        
        return Single<Token>.create { single in
            return self.GetJSON(method: .post, sourceStringURL: "\(BASE_HOST)/auth/refresh/token", parameters: json.dictionaryObject, shouldRefreshToken: false)
                .observe(on: MainScheduler.asyncInstance)
                .subscribe({ (res) in
                    switch res {
                    case .success(let json):
                        do {
                            let token = try JSONDecoder().decode(Token.self, from: try json.rawData())
                            guard let user = UserStore.shared.user.value else {
                                return
                            }
                            user.tokens = token
                            UserStore.shared.user.accept(user)
                            single(.success(token))
                        } catch let error {
                            single(.failure(error))
                        }
                    case .failure(let error):
                        single(.failure(error))
                    }
                })
        }
    }
    
    // swiftlint:disable function_body_length
    func GetJSON(method: HTTPMethod = .get, sourceStringURL: String,
                 header: HTTPHeaders = [:],
                 parameters: [String: Any]? = nil,
                 encoding: ParameterEncoding = JSONEncoding.default,
                 shouldRefreshToken: Bool = true) -> Single<JSON> {
        var header = header
        if header.count == 0 {
            do {
                header = ["authorization": "Bearer \(String(describing: try HTTPSService.shared.GetToken()))", "content-type": "application/json", "accept": "application/json"]
            } catch API.Token(let message) {
                print(message)
            } catch {
                print("error")
            }
        }
        var refreshSingle: Single<Bool>?
        let refreshToken: String? = {
            if WidgetVersionManager.shared.isNewWidget {
                return UserStore.shared.newApiToken?.refreshToken
            }
            return UserStore.shared.user.value?.tokens?.refreshToken
        }()
        if let refreshToken = refreshToken, !HTTPSService.refreshInvoked, shouldRefreshToken {
            HTTPSService.refreshInvoked = true
            let body = RefreshTokenBody(refreshToken: refreshToken)
            refreshSingle = self.refreshToken(body: body).do(onSuccess: { _ in
                HTTPSService.refreshInvoked = false
            }, onError: { [weak self] error in
                HTTPSService.refreshInvoked = false
                if let error = error as? HTTPSService.API {
                    if case .Error(let code, _, _) = error, (code == "400" || code == "401") {
                        DispatchQueue.main.async {
                            AlertViewController.showAlert(
                                firstAction: (
                                    action: { [weak self] in self?.logout() },
                                    title: "close".localizedFromJSON,
                                    comleteAction: true,
                                    style: .destructive
                                ),
                                title: "error".localizedFromJSON,
                                text: "logoutErrorSubtitle".localizedFromJSON
                            )
                        }
                    }
                }
            }, onDispose: {
                HTTPSService.refreshInvoked = false
            }).map { _ in
                HTTPSService.refreshInvoked = false
                return false
            }
        } else {
            refreshSingle = .just(true)
        }
        return refreshSingle!.asCompletable().andThen(Single<JSON>.create { single -> Disposable in
            URLCache.shared = URLCache(memoryCapacity: 0, diskCapacity: 0, diskPath: nil)
            return request(method, sourceStringURL, parameters: parameters, encoding: encoding, headers: header)
                .do(onNext: { request in
#if DEBUG
                    guard let request = try? request.convertible.asURLRequest() else {
                        return
                    }
                    let printableHeaders = (request.allHTTPHeaderFields ?? [:]).map { "\($0) = \($1)" }.joined(separator: "\n")
                    let body = String(data: request.httpBody ?? Data(), encoding: .utf8) ?? "empty"
                    print("---REQUEST---\n\n🌍 URL:\n\(method.rawValue) \(sourceStringURL)\n🤖 Headers:\n\(printableHeaders)\n⚙️ Body:\n\(body)\n")
#endif
                })
                .responseData()
                    .flatMapFirst({ (res, data) -> Observable<(HTTPURLResponse, JSON)> in
                        return Observable<(HTTPURLResponse, JSON)>.create { observer in
#if DEBUG
                            if let responseString = String(data: data, encoding: .utf8) {
                                print("---RESPONSE FOR: \(method.rawValue) \(sourceStringURL)\nBODY:\n\(responseString)\n")
                            }
#endif
                            
                            let json = JSON(data)
                            
                            if !(200 ... 399).contains(res.statusCode) {
                                observer.onError(API.Error(code: "\(res.statusCode)", type: json["type"].stringValue, message: json["message"].rawString()!))
                            } else {
                                observer.onNext((res, json))
                            }
                            observer.onCompleted()
                            return Disposables.create()
                        }
                    })
                    .retry(when: { (errorObservable) -> Observable<Never> in
                        errorObservable.flatMap({ (error) -> Completable in
                            switch error {
                            case API.Error(let code, _, let message):
                                if code == "401" && message == "wrong_pass"
                                    || code == "401" && message == "Wrong password"
                                    || message == "User with this username does not exist" {
                                    DispatchQueue.main.async {
                                        AlertViewController.showAlert(
                                            firstAction: (
                                                action: { [weak self] in self?.reset(); self?.retryCount = 0 },
                                                title: "close".localizedFromJSON,
                                                comleteAction: true,
                                                style: .destructive
                                            ),
                                            title: "error".localizedFromJSON,
                                            text: "wrongUsername".localizedFromJSON
                                        )
                                    }
                                    return Completable.error(error)
                                } else if code == "401" && message == "Unauthorized"
                                            || code == "403" {
                                    let refreshToken: String? = {
                                        if WidgetVersionManager.shared.isNewWidget {
                                            return UserStore.shared.newApiToken?.refreshToken
                                        }
                                        return UserStore.shared.user.value?.tokens?.refreshToken
                                    }()
                                    guard let refreshToken = refreshToken else {
                                        DispatchQueue.main.async {
                                            AlertViewController.showAlert(
                                                firstAction: (
                                                    action: { [weak self] in self?.reset(); self?.retryCount = 0 },
                                                    title: "close".localizedFromJSON,
                                                    comleteAction: true,
                                                    style: .destructive
                                                ),
                                                title: "error".localizedFromJSON,
                                                text: "logoutErrorSubtitle".localizedFromJSON
                                            )
                                        }
                                        return .error(error)
                                    }
                                    if self.retryCount == 3 {
                                        DispatchQueue.main.async {
                                            AlertViewController.showAlert(
                                                firstAction: (
                                                    action: { [weak self] in self?.reset(); self?.retryCount = 0 },
                                                    title: "close".localizedFromJSON,
                                                    comleteAction: true,
                                                    style: .destructive
                                                ),
                                                title: "error".localizedFromJSON,
                                                text: "logoutErrorSubtitle".localizedFromJSON
                                            )
                                        }
                                        return .error(error)
                                    }
                                    self.retryCount += 1
                                    return self.refreshToken(body: RefreshTokenBody(refreshToken: refreshToken)).asCompletable()
                                } else if code == "500" && message == "Provided refresh token is not valid" {
                                    DispatchQueue.main.async {
                                        AlertViewController.showAlert(
                                            firstAction: (
                                                action: {  },
                                                title: "close".localizedFromJSON,
                                                comleteAction: true,
                                                style: .destructive
                                            ),
                                            title: "error".localizedFromJSON,
                                            text: "somethingWentWrong".localizedFromJSON
                                        )
                                    }
                                    return Completable.error(error)
                                } else {
                                    return Completable.error(error)
                                }
                            default:
                                return Completable.error(error)
                            }
                        }).asObservable()
                    })
                    .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
                    .subscribe(onNext: { ( _, data) in
                        single(.success(data))
                    }, onError: { (error) in
                        single(.failure(error))
                    })
        })
    }
    
    private func reset() {
        if let user = UserStore.shared.user.value {
            let delegate = UIApplication.shared.delegate as? AppDelegate
            if !WidgetVersionManager.shared.isNewWidget {
                AuthApi.shared.resetRefreshToken(body: UserIdBody(userId: user._id), and: delegate?.pushToken ?? "")
                    .subscribe()
                    .disposed(by: self.disposeBag)
            } else {
                ProfileNetwork.shared.logout()
                    .do(onCompleted: {
                        UserStore.shared.newApiToken = nil
                    })
                    .subscribe()
                    .disposed(by: disposeBag)
            }
            UserStore.shared.user.accept(nil)
        }
    }
    
    private func logout() {
        guard let user = UserStore.shared.user.value,
              let delegate = UIApplication.shared.delegate as? AppDelegate else {
            return
        }
        
        let switcher = delegate.loginSwitcher
        let disposeBag = delegate.disposeBag
        if !WidgetVersionManager.shared.isNewWidget {
            AuthApi.shared.resetRefreshToken(body: UserIdBody(userId: user._id), and: delegate.pushToken ?? "")
                .subscribe()
                .disposed(by: disposeBag)
        } else {
            ProfileNetwork.shared.logout()
                .do(onCompleted: {
                    UserStore.shared.newApiToken = nil
                })
                .subscribe()
                .disposed(by: disposeBag)
        }
        UserStore.shared.user.accept(nil)
        HTTPSService.refreshInvoked = false
        
        DispatchQueue.main.async {
            switcher.updateRootViewController(application: UIApplication.shared, disposeBag: disposeBag)
        }
    }
}

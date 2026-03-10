//
//  AuthApi.swift
//  EyezonBusiness
//
//  Created by  MoreBlood on 8/7/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation
import RxSwift
import SwiftyJSON
import RxRelay
import RxAlamofire
import Alamofire

enum AuthError: Error {
    case loggedOut(String)
}

class AuthApi: AuthApiProtocol {
    
    public static let shared = AuthApi()
    
    private func signInRu(json: JSON) -> Observable<(HTTPURLResponse, Data)> {
        //        #if DEBUG
        //        return signInSandbox(json: json)
        //        #endif
        return request(.post, "\(RU_SERVERS.api)/auth/login", parameters: json.dictionaryObject,
                       encoding: JSONEncoding.default, headers: ["FAKE": "EMPTY"]).responseData()
    }
    
    private func signInEu(json: JSON) -> Observable<(HTTPURLResponse, Data)> {
        return request(.post, "\(EU_SERVERS.api)/auth/login", parameters: json.dictionaryObject,
                       encoding: JSONEncoding.default, headers: ["FAKE": "EMPTY"]).responseData()
    }
    
    private func signInUs(json: JSON) -> Observable<(HTTPURLResponse, Data)> {
        return request(.post, "\(US_SERVERS.api)/auth/login", parameters: json.dictionaryObject,
                       encoding: JSONEncoding.default, headers: ["FAKE": "EMPTY"]).responseData()
    }
    
    private func signInSandbox(json: JSON) -> Observable<(HTTPURLResponse, Data)> {
        return request(.post, "\(SANDBOX_SERVERS.api)/auth/login", parameters: json.dictionaryObject,
                       encoding: JSONEncoding.default, headers: ["FAKE": "EMPTY"]).responseData()
    }
    
    func signIn(body: AuthBody) -> Single<User> {
        if WidgetVersionManager.shared.isNewWidget {
            return LoginNetwork.shared.login(
                email: body.email,
                password: body.password
            ).flatMap {
                ProfileNetwork.shared.getUser(userId: $0.userId)
            }
        }
        var json: JSON = JSON()
        do {
            if body.apnToken.isEmpty {
                json["email"].stringValue = body.email
                json["password"].stringValue = body.password
            } else {
                let jsonData = try JSONEncoder().encode(body)
                json = try JSON.init(data: jsonData)
            }
        } catch let error {
            return Single.error(error)
        }
        if HostConfigurer.manualSetted == true {
            return Single<User>.create { single in
                HTTPSService.shared.GetJSON(method: .post, sourceStringURL: "\(BASE_HOST)/auth/login", header: ["FAKE": "EMPTY"], parameters: json.dictionaryObject, shouldRefreshToken: false)
                    .subscribe({ (res) in
                        switch res {
                        case .success(let json):
                            do {
                                let user = try JSONDecoder().decode(User.self, from: try json.rawData())
                                single(.success(user))
                            } catch let error {
                                single(.failure(error))
                            }
                        case .failure(let error):
                            single(.failure(error))
                        }
                    })
            }
        }
        let requestRu = signInRu(json: json)
        let requestEu = signInEu(json: json)
        let requestUs = signInUs(json: json)
        return Observable
            .zip(requestEu.asObservable(), requestUs.asObservable(), requestRu.asObservable())
            .flatMap({ (responseEu, responseUs, responseRu) -> Observable<User> in
                return Observable.create { (observer) -> Disposable in
                    if responseEu.0.statusCode == 200 {
                        do {
                            let user = try JSONDecoder().decode(User.self, from: responseEu.1)
                            HostConfigurer.setChoosenCountry(onlyServerCode: "eu")
                            observer.onNext(user)
                        } catch _ { }
                    }
                    if responseUs.0.statusCode == 200 {
                        do {
                            let user = try JSONDecoder().decode(User.self, from: responseUs.1)
                            HostConfigurer.setChoosenCountry(onlyServerCode: "us")
                            observer.onNext(user)
                        } catch _ { }
                    }
                    if responseRu.0.statusCode == 200 {
                        do {
                            let user = try JSONDecoder().decode(User.self, from: responseRu.1)
                            HostConfigurer.setChoosenCountry(onlyServerCode: "ru")
                            observer.onNext(user)
                        } catch _ { }
                    }
                    observer.onCompleted()
                    return Disposables.create()
                }
            })
            .asSingle()
    }
    
    func updatePushToken(token: String) -> Completable {
        if WidgetVersionManager.shared.isNewWidget, let user = UserStore.shared.user.value {
            return ProfileNetwork.shared.updateAPNSToken(userId: user._id, token: token)
        }
        return Completable.create { completable in
            if let user = UserStore.shared.user.value {
                return HTTPSService.shared.GetJSON(method: .post, sourceStringURL: "\(BASE_HOST)/user/\(user._id)/token", parameters: ["apnToken": token], shouldRefreshToken: false).subscribe({ (res) in
                    switch res {
                    case .success:
                        completable(.completed)
                    case .failure(let error):
                        completable(.error(error))
                    }
                })
            } else {
                completable(.error(AuthError.loggedOut("Can't update token cause user is not logged in")))
                return Disposables.create()
            }
        }
    }
    
    func resetRefreshToken(body: UserIdBody, and token: String) -> Single<DefaultResponse> {
        var json: JSON = JSON()
        do {
            let jsonData = try JSONEncoder().encode(body)
            json = try JSON.init(data: jsonData)
            if !token.isEmpty {
                json["apnToken"].stringValue = token
            }
        } catch let error {
            return Single.error(error)
        }
        return Single<DefaultResponse>.create { single in
            HTTPSService.shared.GetJSON(method: .post, sourceStringURL: "\(BASE_HOST)/auth/reset", parameters: json.dictionaryObject, shouldRefreshToken: false)
                .subscribe({ (res) in
                    switch res {
                    case .success(let json):
                        do {
                            let response = try JSONDecoder().decode(DefaultResponse.self, from: try json.rawData())
                            UserStore.shared.user.accept(nil)
                            single(.success(response))
                        } catch let error {
                            single(.failure(error))
                        }
                    case .failure(let error):
                        single(.failure(error))
                    }
                })
        }
    }
}

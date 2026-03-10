//
//  LoginNetwork.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 19.08.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation
import RxSwift
import SwiftyJSON
import Alamofire

final class LoginNetwork: BaseNetwork {
    static let shared = LoginNetwork()
    
    private enum Methods: String {
        case login = "auth/login"
        case refresh = "auth/access/refresh"
    }
        
    func login(
        email: String,
        password: String
    ) -> Single<LoginResponse> {
        var json = JSON()
        json["username"].stringValue = email
        json["password"].stringValue = password

        return Single<LoginResponse>.create { single in
            HTTPSService.shared.GetJSON(
                method: .post,
                sourceStringURL: "\(apiUrl)/\(Methods.login.rawValue)",
                parameters: json.dictionaryObject,
                shouldRefreshToken: false)
                .subscribe { (res) in
                    switch res {
                    case .success(let json):
                        do {
                            let response = try JSONDecoder().decode(LoginResponse.self, from: try json.rawData())
                            let token = Token(accessToken: response.accessToken, refreshToken: response.refreshToken)
                            UserStore.shared.newApiToken = token
                            single(.success(response))
                        } catch let error {
                            single(.failure(error))
                        }
                    case .failure(let error):
                        single(.failure(error))
                    }
                }
        }
    }
    
    func refresh() -> Single<Token> {
        guard let refreshToken = UserStore.shared.newApiToken?.refreshToken else {
            return .never()
        }
        
        var headers = self.headers
        headers["refresh-token"] = refreshToken
        
        return Single<Token>.create { single in
            HTTPSService.shared.GetJSON(
                method: .get,
                sourceStringURL: "\(apiUrl)/\(Methods.refresh.rawValue)",
                header: headers
            ).subscribe { result in
                switch result {
                case .success(let json):
                    guard let accessToken = json["accessToken"].string else {
                        return
                    }
                    let token = Token(accessToken: accessToken, refreshToken: refreshToken)
                    UserStore.shared.newApiToken = token
                    single(.success(token))
                case .failure(let error):
                    single(.failure(error))
                }
            }
        }
    }
}

//
//  AuthApiProtocol.swift
//  EyezonBusiness
//
//  Created by  MoreBlood on 8/6/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation
import RxSwift

protocol AuthApiProtocol {
    func signIn(body: AuthBody) -> Single<User>
    func resetRefreshToken(body: UserIdBody, and token: String) -> Single<DefaultResponse>
    func updatePushToken(token: String) -> Completable
}

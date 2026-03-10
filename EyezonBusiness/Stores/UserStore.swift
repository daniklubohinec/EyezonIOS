//
//  UserStore.swift
//  EyezonBusiness
//
//  Created by  MoreBlood on 8/10/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

class UserStore {
    
    static let shared = UserStore()
    
    let disposeBag = DisposeBag()
    
    let user = BehaviorRelay<User?>.init(value: {
        guard let data = UserDefaults.standard.data(forKey: "user") else { return nil }
        let _user = try? JSONDecoder().decode(User.self, from: data)
        return _user
    }())
    
    var isTokenUpdated: Bool {
        get {
            return UserDefaults.standard.bool(forKey: #function)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: #function)
        }
    }
    
    var alwaysShowTemplate: Bool {
        get {
            return UserDefaults.standard.bool(forKey: #function)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: #function)
        }
    }
    
    var notificationDidDeny: Bool {
        get {
            return UserDefaults.standard.bool(forKey: #function)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: #function)
        }
    }
    var isFrontCameraByDefault: Bool {
        get {
            return UserDefaults.standard.bool(forKey: #function)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: #function)
        }
    }
    var newApiToken: Token? {
        get {
            guard let data = UserDefaults.standard.data(forKey: #function),
                  let token = try? JSONDecoder().decode(Token.self, from: data) else {
                return nil
            }
            return token
        }
        set {
            guard let data = try? JSONEncoder().encode(newValue) else {
                return
            }
            UserDefaults.standard.set(data, forKey: #function)
        }
    }
    
    var isLoggedOut = false
    
    init() {
        Observable.of(UserStore.convertToAny(user, "user"))
            .merge()
            .subscribe(onNext: { value in
                if value.1 == "user" {
                    UserDefaults.standard.set(try? JSONEncoder().encode(value.0 as? User), forKey: value.1)
                } else if value.1 == "businessStatus" {
                    UserDefaults.standard.set((value.0 as? UserType)?.rawValue, forKey: value.1)
                } else {
                    UserDefaults.standard.set(value.0, forKey: value.1)
                }
                UserDefaults.standard.synchronize()
            })
            .disposed(by: disposeBag)
    }
    
    static func convertToAny<T>(_ obs: BehaviorRelay<T>, _ key: String) -> Observable<(Any, String)> {
        return obs.asObservable().flatMap { Observable.just(($0 as Any, key))}
    }
}

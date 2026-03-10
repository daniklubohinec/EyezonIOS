//
//  BitrateService.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 20.10.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation
import RxSwift

class BitrateService {
    static let shared = BitrateService()
    
    private init() { }
    
    func getBitrateFor(mediaSessionId: String, recordsUrl: String) -> Single<Bitrate> {
        let parameters = ["mediaSessionId": mediaSessionId]
        return Single<Bitrate>.create { (single) -> Disposable in
            return HTTPSService.shared
                .GetJSON(method: .post, sourceStringURL: "\(recordsUrl)/rest-api/stream/metrics",
                         header: ["FAKE": "EMPTY"], parameters: parameters,
                         shouldRefreshToken: false)
                .subscribe { (res) in
                    switch res {
                    case let .success(json):
                        do {
                            let bitrate = try JSONDecoder().decode(Bitrate.self, from: json.rawData())
                            single(.success(bitrate))
                        } catch let error {
                            single(.failure(error))
                        }
                    case let .failure(error):
                        single(.failure(error))
                    }
                }
        }
    }
}

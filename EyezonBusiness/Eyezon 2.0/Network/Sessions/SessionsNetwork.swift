//
//  SessionsNetwork.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 20.08.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation
import RxSwift
import SwiftyJSON

final class SessionsNetwork: BaseNetwork {
    static let shared = SessionsNetwork()
    
    private enum Methods: String {
        case getSessions = "/rest/sessions/streamers"
        case getSession = "/rest/sessions"
        case getStreams = "/rest/streams/sessions"
    }
    
    func getRecordedStreams(sessionId: Int) -> Single<[RecordedStream]> {
        let headers = self.headers
        return .create { single in
            return HTTPSService.shared.GetJSON(
                method: .get,
                sourceStringURL: "\(apiUrl)\(Methods.getStreams.rawValue)/\(sessionId)",
                header: headers
            ).subscribe { result in
                switch result {
                case .success(let json):
                    do {
                        let item = try JSONDecoder().decode(RecordedStreamReponse.self, from: try json.rawData())
                        single(.success(item.data))
                    } catch let error {
                        single(.failure(error))
                    }
                case .failure(let error):
                    single(.failure(error))
                }
            }
        }
    }
    
    func getSessions(
        userId: String,
        type: DialogType?,
        limit: Int,
        offset: Int,
        page: Int,
        sort: String = "updatedAt"
    ) -> Single<SessionsResponseProtocol> {
        let headers = self.headers
        var sourceURLString = "\(apiUrl)\(Methods.getSessions.rawValue)/\(userId)"
        if let type = type {
            if type == .Rejected {
                sourceURLString = "\(apiUrl)\(Methods.getSessions.rawValue)/\(userId)?archived=true"
            } else {
                sourceURLString = "\(apiUrl)\(Methods.getSessions.rawValue)/\(userId)?state=\(type.rawValue)&archived=false"
            }
            sourceURLString.append("&limit=\(limit)&offset=\(offset)&page=\(page)&sort=\(sort)")
        }
        return .create { single in
            return HTTPSService.shared.GetJSON(
                method: .get,
                sourceStringURL: sourceURLString,
                header: headers,
                shouldRefreshToken: type == .Active
            ).subscribe { result in
                switch result {
                case .success(let json):
                    do {
                        let value = try JSONDecoder().decode(SessionsResponse.self, from: try json.rawData())
                        single(.success(value))
                    } catch let error {
                        single(.failure(error))
                    }
                case .failure(let error):
                    single(.failure(error))
                }
            }
        }
    }
    
    func getSession(
        sessionId: String
    ) -> Single<Dialog> {
        let headers = self.headers
        return .create { single in
            return HTTPSService.shared.GetJSON(
                method: .get,
                sourceStringURL: "\(apiUrl)\(Methods.getSession.rawValue)/\(sessionId)",
                header: headers
            ).subscribe { result in
                switch result {
                case .success(let json):
                    do {
                        let session = try JSONDecoder().decode(Dialog.self, from: try json.rawData())
                        single(.success(session))
                    } catch let error {
                        single(.failure(error))
                    }
                case .failure(let error):
                    single(.failure(error))
                }
            }
        }
    }
}

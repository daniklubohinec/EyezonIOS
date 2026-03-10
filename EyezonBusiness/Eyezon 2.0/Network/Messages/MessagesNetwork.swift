//
//  MessagesNetwork.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 21.08.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation
import RxSwift

enum StreamState: String, Codable {
    case ONGOING
    case FINISHED
}

struct StreamRecordingPath: Codable {
    let recordingUrl: String
}

struct RecordedStream: Codable {
    let id: Int
    let sessionId: Int
    let recordingPartsUrls: [StreamRecordingPath]
    let state: StreamState
}

final class MessagesNetwork: BaseNetwork {
    static let shared = MessagesNetwork()
    
    private enum Methods: String {
        case messages = "rest/messages/sessions"
    }
    
    func getMessages(
        sessionId: Int
    ) -> Single<[Message]> {
        let headers = self.headers
        return .create { single in
            return HTTPSService.shared.GetJSON(
                method: .get,
                sourceStringURL: "\(apiUrl)/\(Methods.messages.rawValue)/\(sessionId)",
                header: headers
            ).subscribe { result in
                switch result {
                case .success(let json):
                    do {
                        let messages = try JSONDecoder().decode(MessageResponse.self, from: try json.rawData())
                        single(.success(messages.data))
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

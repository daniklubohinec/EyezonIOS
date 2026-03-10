//
//  ButtonNetwork.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 19.08.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation
import RxSwift
import SwiftyJSON
import Alamofire

enum ButtonAnalyticEvents: String {
    case STREAM_STARTED
    case SUBTITLES_SENT
    case STREAMER_DECLINED_SUBTITLES
    case STREAMER_ACCEPTED_SUBTITLES
    case SUBTITLES_ERROR
    case STREAMER_ASKED_TWO_WAY_STREAM
    case STREAMER_CLOSED_STREAM
}

final class ButtonNetwork: BaseNetwork {
    static let shared = ButtonNetwork()
    
    private enum Methods: String {
        case mobile = "analytics/mobile-events"
        case stream = "analytics/stream-events"
    }
    
    func emitButtonEvent(
        request: StatisticEventRequest
    ) -> Completable {
        guard let data = try? JSONEncoder().encode(request),
                let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return .empty()
        }
        let headers = self.headers
        return Completable.create { compeltable in
            HTTPSService.shared.GetJSON(
                method: .post,
                sourceStringURL: "\(apiUrl)/\(Methods.mobile.rawValue)",
                header: headers,
                parameters: json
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
    
    func emitStreamEvent(
        request: StreamStatisticsRequest
    ) -> Completable {
        guard let data = try? JSONEncoder().encode(request),
                let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return .empty()
        }
        let headers = self.headers
        return Completable.create { compeltable in
            HTTPSService.shared.GetJSON(
                method: .post,
                sourceStringURL: "\(apiUrl)/\(Methods.stream.rawValue)",
                header: headers,
                parameters: json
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

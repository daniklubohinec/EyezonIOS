//
//  SessionsResponse.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 20.08.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation

protocol SessionsResponseProtocol {
    var data: [Dialog] { get set }
    var total: Int { get set }
    var count: Int { get set }
    var pageCount: Int { get set }
    var page: Int { get set }

}

struct SessionsResponse: Codable, SessionsResponseProtocol {
    var data: [Dialog]
    var total: Int
    var count: Int
    var pageCount: Int
    var page: Int
}

struct MessageResponse: Codable {
    var data: [Message]
}

struct RecordedStreamReponse: Codable {
    let data: [RecordedStream]
}

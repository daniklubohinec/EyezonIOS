//
//  StreamModel.swift
//  EyezonBusiness
//
//  Created by Pavel Kuhayeu on 9/10/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa
import RxDataSources

enum StatusOfConnection {
    case goodConnection
    case badConnection
    case noConnection
}

enum PutInCartState {
    case ready
    case sent
    case accepted
    case declined
}

enum VideoRequestState {
    case ready
    case sent
    case accepted
}

enum ScreenshotError: Error {
    case contextNil(String)
    case screenshotError(String)
}

struct StreamMessagesSection {
    var header: String
    var items: [Item]
}

enum StreamMessageCellModel: Hashable {
    
    case TextMessage(Message)
    case UserEnteredStream(Message)
    case UserLeavedStream(Message)
    
    var message: Message {
        switch self {
        case .TextMessage(let message):
            return message
        case .UserEnteredStream(let message):
            return message
        case .UserLeavedStream(let message):
            return message
        }
    }
}

extension StreamMessageCellModel {
    static func sortByDate(this: StreamMessageCellModel, that: StreamMessageCellModel) -> Bool {
        return this.message.createdAtAsDate() > that.message.createdAtAsDate()
    }
    
    static func sortByDateViceVersa(this: StreamMessageCellModel, that: StreamMessageCellModel) -> Bool {
        return this.message.createdAtAsDate() < that.message.createdAtAsDate()
    }
}

extension StreamMessageCellModel: IdentifiableType, Equatable {
    typealias Identity = Message
    
    var identity: Identity {
        self.message
    }
    
    static func == (lhs: StreamMessageCellModel, rhs: StreamMessageCellModel) -> Bool {
        lhs.message._id == rhs.message._id
    }
}

extension StreamMessagesSection: AnimatableSectionModelType {
    typealias Item = StreamMessageCellModel
    
    var identity: String {
        header
    }
    
    init(original: StreamMessagesSection, items: [Item]) {
        self = original
        self.items = items
    }
}

struct UserInGroup {
    let name: String
    let isOwner: Bool
    let ownerColor = R.color.cFF2D55()
    var color = UserInGroupColors.colors.filter({ $0 != R.color.cFF2D55() }).randomElement()
}

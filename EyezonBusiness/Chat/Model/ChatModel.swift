//
//  ChatModel.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 03/10/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import RxSwift
import RxDataSources
import RxCocoa

enum MessageCellModel {
    case TextMessage(Message)
    case ImageMessage(Message)
    case VideoMessage(Message)
    case VoiceMessage(Message)
    case DialogEnd(Message)
    
    var message: Message {
        switch self {
        case .TextMessage(let message):
            return message
        case .ImageMessage(let message):
            return message
        case .VideoMessage(let message):
            return message
        case .VoiceMessage(let message):
            return message
        case .DialogEnd(let message):
            return message
        }
    }
}

extension MessageCellModel: IdentifiableType, Equatable {
    typealias Identity = Message
    
    var identity: Identity {
        self.message
    }
    
    static func == (lhs: MessageCellModel, rhs: MessageCellModel) -> Bool {
        lhs.message._id == rhs.message._id
    }
}

struct MessagesSection {
    var header: String
    var items: [Item]
}

extension MessagesSection: AnimatableSectionModelType {
    typealias Item = MessageCellModel
    
    var identity: String {
        header
    }
    
    init(original: MessagesSection, items: [Item]) {
        self = original
        self.items = items
    }
}

//
//  Message.swift
//  EyezonBusiness
//
//  Created by  MoreBlood on 7/27/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

enum MessageType: String, Codable, Hashable {
    case Dialog = "DIALOG"
    case Stream = "STREAM"
}

struct MessagesResponse: Codable {
    var data: [Message]
    var count: Int
}

enum ParticipantType: String, Codable {
    case CLIENT, STREAMER, GUEST
}

enum ParticipantState: String, Codable {
    case minimized = "MINIMIZED"
    case closed = "CLOSED"
    case opened = "OPENED"
}

struct Participant: Codable {
    var sessionId: Int
    var userLastName: String?
    var userFirstName: String?
    var userId: Int
    var type: ParticipantType
    var online: Bool? = false
    var state: ParticipantState?
    
    var name: String {
        if userFirstName == nil,
           userLastName == nil {
            return ""
        }
        if let firstName = userFirstName, userLastName == nil {
            return firstName
        }
        if let lastName = userLastName, userFirstName == nil {
            return lastName
        }
        return (userFirstName ?? "") + " " + (userLastName ?? "")
    }
}

class Message: Codable {
    
    struct FormData: Codable {
        let name: String?
        let phone: String?
        let email: String?
    }
    
    var _id: String = ""
    var updatedAt: String = ""
    var createdAt: String = ""
    var user: String = ""
    var dialog: String?
    var type: MessageType?
    var messageText: String = ""
    var attachment: Attachment?
    var isRead: Bool = false
    var isWorkerRead: Bool = false
    var isDeleted: Bool = false
    var highlight: MessageHighlight?
    /// Eyezon 2.0 fields
    var id: Int?
    var text: String?
    var sessionParticipantId: Int?
    var streamId: Int?
    var clientRead: Bool = false
    var attachmentUrl: String?
    var attachmentType: AttachmentType?
    var sessionParticipant: Participant?
    var formData: FormData?
    
    init() {}
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        _id = try container.decodeIfPresent(String.self, forKey: ._id) ?? ""
        updatedAt = (try? container.decode(String.self, forKey: .updatedAt)) ?? ""
        createdAt = (try? container.decode(String.self, forKey: .createdAt)) ?? ""
        user = try container.decodeIfPresent(String.self, forKey: .user) ?? ""
        dialog = try? container.decodeIfPresent(String.self, forKey: .dialog)
        type = try? container.decodeIfPresent(MessageType.self, forKey: .type) ?? .Dialog
        messageText = (try? container.decode(String.self, forKey: .messageText)) ?? ""
        attachment = try? container.decodeIfPresent(Attachment.self, forKey: .attachment)
        isRead = (try? container.decodeIfPresent(Bool.self, forKey: .isRead)) ?? false
        isWorkerRead = (try? container.decodeIfPresent(Bool.self, forKey: .isWorkerRead)) ?? false
        isDeleted = (try? container.decodeIfPresent(Bool.self, forKey: .isDeleted)) ?? false
        highlight = try? container.decodeIfPresent(MessageHighlight.self, forKey: .highlight)
        /// Eyezon 2.0
        id = try container.decodeIfPresent(Int.self, forKey: .id)
        text = try container.decodeIfPresent(String.self, forKey: .text)
        sessionParticipantId = try container.decodeIfPresent(Int.self, forKey: .sessionParticipantId)
        streamId = try container.decodeIfPresent(Int.self, forKey: .streamId)
        clientRead = try container.decodeIfPresent(Bool.self, forKey: .clientRead) ?? false
        attachmentUrl = try container.decodeIfPresent(String.self, forKey: .attachmentUrl)
        attachmentType = try container.decodeIfPresent(AttachmentType.self, forKey: .attachmentType)
        sessionParticipant = try container.decodeIfPresent(Participant.self, forKey: .sessionParticipant)
        if let id = id {
            _id = "\(id)"
            messageText = text ?? ""
            isRead = clientRead
        }
        if let attachmentType = attachmentType, let url = attachmentUrl {
            let attachment = Attachment()
            attachment.type = attachmentType
            attachment.src = URL(string: url)!
        }
        if let sessionParticipant = sessionParticipant {
            user = "\(sessionParticipant.userId)"
            dialog = "\(sessionParticipant.sessionId)"
            if messageText == "[USER_JOINED]" {
                messageText = sessionParticipant.name
                highlight = .guestJoined
            }
            self.convertPersonalDataHighlights()
        }
    }
    
    func convertPersonalDataHighlights() {
        if messageText == "[\(MessageHighlight.personalDataRequested.rawValue)]" {
            highlight = .personalDataRequested
            if let id = UserStore.shared.user.value?.id {
                self.user = "\(id)"
            }
        }
        if messageText.contains("[\(MessageHighlight.personalDataAccepted.rawValue)]:") {
            highlight = .personalDataAccepted
            let text = messageText.replacingOccurrences(
                of: "[\(MessageHighlight.personalDataAccepted.rawValue)]:", with: ""
            )
            
            if let data = text.data(using: .utf8),
               let formData = try? JSONDecoder().decode(FormData.self, from: data) {
                self.formData = formData
            }
        }
        if messageText == "[\(MessageHighlight.personalDataDeclined.rawValue)]" {
            highlight = .personalDataDeclined
        }
        if messageText == "[\(MessageHighlight.personalDataAcceptedWithoutInfo.rawValue)]" {
            highlight = .personalDataAcceptedWithoutInfo
        }
    }
}

class MessagePushPayload: Codable {
    
    var dialogId: String = ""
    
    init() {
    }
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        dialogId = (try? container.decode(String.self, forKey: .dialogId)) ?? ""
    }
}

extension Message {
    func updatedAtAsDate() -> Date {
        let isoDate = self.updatedAt
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ"
        var localeId = dateFormatter.locale.identifier
        if !localeId.hasSuffix("_POSIX") {
            localeId = localeId.appending("_POSIX")
            dateFormatter.locale = Locale(identifier: localeId)
        }
        return dateFormatter.date(from: isoDate) ?? Date()
    }
    
    func createdAtAsDate() -> Date {
        let isoDate = self.createdAt
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ"
        var localeId = dateFormatter.locale.identifier
        if !localeId.hasSuffix("_POSIX") {
            localeId = localeId.appending("_POSIX")
            dateFormatter.locale = Locale(identifier: localeId)
        }
        return dateFormatter.date(from: isoDate) ?? Date()
    }
}

extension Message: Hashable {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(_id)
        hasher.combine(updatedAt)
        hasher.combine(createdAt)
        hasher.combine(user)
        hasher.combine(dialog)
        hasher.combine(type)
        hasher.combine(messageText)
        hasher.combine(attachment)
        hasher.combine(isRead)
        hasher.combine(isWorkerRead)
    }
    
    public static func == (lhs: Message, rhs: Message) -> Bool {
        if lhs === rhs {
            return true
        }
        if lhs._id != rhs._id {
            return false
        }
        if lhs.updatedAt != rhs.updatedAt {
            return false
        }
        if lhs.createdAt != rhs.createdAt {
            return false
        }
        if lhs.user != rhs.user {
            return false
        }
        if lhs.dialog != rhs.dialog {
            return false
        }
        if lhs.type != rhs.type {
            return false
        }
        if lhs.messageText != rhs.messageText {
            return false
        }
        if lhs.attachment != rhs.attachment {
            return false
        }
        if lhs.isRead != rhs.isRead {
            return false
        }
        if lhs.isWorkerRead != rhs.isWorkerRead {
            return false
        }
        return true
    }
}

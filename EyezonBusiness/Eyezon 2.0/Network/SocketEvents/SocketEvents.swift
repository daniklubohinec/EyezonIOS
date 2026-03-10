//
//  SocketEvents.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 20.08.22.
//  Copyright © 2022 Eyezon. All rights reserved.
//

import Foundation

enum OutcomingEventName: String {
    case enterSocket
    case sendMessage
    case acceptSession
    case startStream
    case finishStream
    case setSubtitles
    case subtitlesText
    case setTwoWayStreaming
    case putInCart
    case deleteSession
    case requestPersonalData
    case readMessages
    case updateTimeInSession
}

enum IncomingEventName: String {
    case sessionCreated
    case sessionAccepted
    case messageReceived
    case twoWayStreamingUpdated
    case subtitlesUpdated
    case messageWasRead
    case sessionEntered
    case sessionLeft
    case sessionParticipantStateUpdated
    case sessionDeleted
    case putInCart
    case clientUpdated
    case drawStarted
    case dotDrawn
    case drawEnded
    case personalDataAccepted
    case personalDataDeclined
}

protocol EmitableData {
    var eventName: String { get }
    var parameters: [String: Any] { get }
}

struct SessionCreatedPayload: IncomingEvent, Codable {
    var dialog: Dialog
}

struct MessageReceivedPayload: IncomingEvent, Codable {
    var message: Message
}

struct SubtitlesUpdatedPayload: IncomingEvent, Codable {
    let enabled: Bool
    let streamId: Int
    let sessionId: Int
    let userId: Int
}

struct TwoWayStreamingUpdatedPayload: IncomingEvent, Codable {
    let enabled: Bool
    let streamId: Int
    let sessionId: Int
    let userId: Int
}

struct SessionAcceptPayload: EmitableData {
    var eventName: String {
        OutcomingEventName.acceptSession.rawValue
    }
    
    let userId: Int
    let sessionId: Int
    
    var parameters: [String: Any] {
        [
            "userId": userId,
            "sessionId": sessionId
        ]
    }
}

struct SessionAcceptedPayload: Codable {
    let sessionId: Int
    let userId: Int?
}

struct AckModel: Codable {
    let message: String
    let error: String?
}

struct SendMessagePayload: EmitableData {
    var eventName: String {
        OutcomingEventName.sendMessage.rawValue
    }
    
    var parameters: [String: Any] {
        [
            "sessionId": Int(message.dialogId)!,
            "userId": Int(message.userId)!,
            "text": message.messageText.isEmpty ? NSNull() : message.messageText,
            "attachmentUrl": message.attachmentUrl ?? NSNull(),
            "attachmentType": message.attachmentType  ?? NSNull()
        ]
    }
    let message: SocketMessage
    
}

struct StreamStartPayload: EmitableData {
    var eventName: String {
        OutcomingEventName.startStream.rawValue
    }
    let userId: Int
    let sessionId: Int
    let recordUrl: String
    
    var parameters: [String: Any] {
        [
            "sessionId": sessionId,
            "userId": userId,
            "recordingUrl": recordUrl
        ]
    }
}

struct StreamFinishPayload: EmitableData {
    var eventName: String {
        OutcomingEventName.finishStream.rawValue
    }
    let streamId: Int
    let sessionId: Int
    
    var parameters: [String: Any] {
        [
            "sessionId": sessionId,
            "streamId": streamId
        ]
    }
}

struct SubtitlesTextPayload: EmitableData {
    var eventName: String {
        OutcomingEventName.subtitlesText.rawValue
    }
    
    let streamId: Int
    let sessionId: Int
    let text: String
    
    var parameters: [String: Any] {
        [
            "sessionId": sessionId,
            "streamId": streamId,
            "text": text
        ]
    }
}

struct SubtitlesStreamPayload: EmitableData {
    var eventName: String {
        OutcomingEventName.setSubtitles.rawValue
    }
    
    let enabled: Bool
    let streamId: Int
    let sessionId: Int
    let userId: Int
    
    var parameters: [String: Any] {
        [
            "sessionId": sessionId,
            "streamId": streamId,
            "enabled": enabled,
            "userId": userId
        ]
    }
}

struct TwoWayStreamPayload: EmitableData {
    var eventName: String {
        OutcomingEventName.setTwoWayStreaming.rawValue
    }
    
    let enabled: Bool
    let streamId: Int
    let sessionId: Int
    let userId: Int
    
    var parameters: [String: Any] {
        [
            "sessionId": sessionId,
            "streamId": streamId,
            "enabled": enabled,
            "userId": userId
        ]
    }
}

struct EnterSocketPayload: EmitableData {
    var eventName: String {
        SocketEvent.socketConnectTo.rawValue
    }
    let userId: Int
    
    var parameters: [String: Any] {
        ["userId": userId]
    }
}

struct PutInCartSKUPayload: EmitableData {
    var eventName: String {
        OutcomingEventName.putInCart.rawValue
    }
    
    let sessionId: Int
    let streamId: Int
    let sku: String
    let putInCartStatus: PutInCart

    var parameters: [String: Any] {
        [
            "sessionId": sessionId,
            "streamId": streamId == 0 ? NSNull() : streamId,
            "sku": sku.isEmpty ? NSNull() : sku,
            "putInCartStatus": putInCartStatus.rawValue
        ]
    }
}

struct NewPutInCartEvent: EmitableData {
    var eventName: String {
        OutcomingEventName.putInCart.rawValue
    }
    let sessionId: Int
    let streamId: Int
    let putInCartStatus: PutInCart

    var parameters: [String: Any] {
        [
            "sessionId": sessionId,
            "streamId": streamId == 0 ? NSNull() : streamId,
            "putInCartStatus": putInCartStatus.rawValue
        ]
    }
}

struct DeleteSession: EmitableData {
    var eventName: String {
        OutcomingEventName.deleteSession.rawValue
    }
    let sessionId: Int
    
    var parameters: [String: Any] {
        [
            "sessionId": sessionId
        ]
    }
}

struct ParticipantUpdatedPayload: Codable {
    let firstName: String?
    let lastName: String?
    let sessionId: Int
    let id: Int
}

struct SessionParticipantStateUpdated: IncomingEvent, Codable {
    let userId: Int
    let sessionId: Int
    let state: ParticipantState?
}

struct ClientUpdated: IncomingEvent {
    let firstName: String?
    let lastName: String?
    let sessionId: Int
    let id: Int
}

struct DotStarted: IncomingEvent, Codable {
    let sessionId: Int
}

struct DotDrawn: IncomingEvent, Codable {
    private enum Constants {
        static let videoWidth: CGFloat = 640
        static let videoHeight: CGFloat = 480
        static let aspectRatio: CGFloat = videoHeight / videoWidth
    }
    struct Position: Codable {
        let x: Float
        let y: Float
    }
    
    let userId: Int
    let sessionId: Int
    let position: Position
    
    fileprivate var screenWidth: CGFloat {
        UIScreen.main.bounds.width
    }
    
    func getValidPoint(streamScreenHeight: CGFloat) -> CGPoint {
        let streamScreenHeight = streamScreenHeight - 29
        let absoluteX = CGFloat(position.x * Float(screenWidth) / 100) - 50.0
        let absoluteY = CGFloat(position.y * Float(streamScreenHeight) / 100) - 50.0
        return CGPoint(x: absoluteX, y: absoluteY)
    }
}

struct DotEnded: IncomingEvent, Codable {
    let sessionId: Int
}

struct PersonalDataRequestPayload: EmitableData {
    var eventName: String {
        OutcomingEventName.requestPersonalData.rawValue
    }
    
    let sessionId: Int
    
    var parameters: [String: Any] {
        [
            "sessionId": sessionId
        ]
    }
}

struct PersonalDataAccepted: IncomingEvent, Codable {
    let sessionId: Int
    let name: String?
    let phone: String?
    let email: String?
}

struct PersonalDataDeclined: IncomingEvent, Codable {
    let sessionId: Int
}

struct ReadMessagesPayload: EmitableData {
    var eventName: String {
        OutcomingEventName.readMessages.rawValue
    }
    let sessionId: Int
    let userId: Int
    
    var parameters: [String: Any] {
        [
            "sessionId": sessionId,
            "userId": userId
        ]
    }
}

struct UpdateTimeInSessionPayload: EmitableData {
    var eventName: String {
        OutcomingEventName.updateTimeInSession.rawValue
    }
    
    let userId: Int
    let sessionId: Int
    let timeInc: Int
    
    var parameters: [String: Any] {
        [
            "userId": userId,
            "sessionId": sessionId,
            "timeInc": timeInc
        ]
    }
}

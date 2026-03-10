//
// Created by Pavel Kuhayeu on 9/26/19.
// Copyright (c) 2019 Eyezon. All rights reserved.
//

import Foundation

enum SocketEvent: String {
    case socketNewMessage = "received"
    case socketEnterDialog = "enterDialog"
    case socketMessageReceived = "receivedDialog"
    case socketReceiveStreamMessage = "receivedOnStream"
    case socketNewDialog = "dialogCreated"
    case socketDialogAccepted = "dialogAccepted"
    case socketReadAllMessages = "workerReadMessage"
    case socketDialogDeleted = "dialogDeleted"
    case socketDeleteDialog = "deleteDialogRat"
    case socketMarkSpamDialog = "markSpamDialog"
    case socketDeleteMessage = "deleteMessage"
    case socketDeletedMessage = "messageDeleted"
    
    case socketSendMessage = "message"
    case socketStreamFinished = "streamFinished"
    case socketEnterUserOnStream = "notifyEnterStream"
    case socketLeaveUserOnStream = "notifyLeaveStream"
    
    case socketConnectTo = "enterSocket"
    case socketAcceptDialog = "acceptDialog"
    case socketAcceptedDialog = "accepted"
    case socketMessageWasRead = "messageWasRead"
    case clientLeftDialog = "clientLeftDialog"
    case clientEnteredDialog = "clientEnteredDialog"
    
    case socketSetPutInCart = "setPutInCart"
    case socketPutInCartUpdated = "putInCartUpdated"
    
    // Draws events
    case socketUserStartDrawing = "drawStarted"
    case socketUserEndDrawing = "drawEnded"
    case socketDotDrawed = "dotDrawn"
    
    case returnDialog = "returnDialog"
    
    case setAppointment = "setAppointment"
    case appointmentUpdated = "appointmentUpdated"
    case updateWorkerTimeInDialog
    case deleteDialogsArray
    
    case videoRequest
    case subtitlesRequested
    case cancelSubtitles
    case setSubtitlesStatus
    case sendSubtitles
    case sendStreamStarted
}

protocol IncomingEvent {
}

struct NewMessageEvent: IncomingEvent {
    var dialog: Dialog
}

struct NewChatMessageEvent: IncomingEvent {
    var message: Message
}

struct ReceivedOnStreamEvent: IncomingEvent {
    var message: Message
}

struct NewRequestEvent: IncomingEvent {
    var request: Dialog
}

struct DeletedDialogEvent: IncomingEvent {
    var dialogId: String
}

struct DialogAcceptedEvent: IncomingEvent {
    var dialogId: String
    var userId: String?
    var isSucceed: Bool
}

struct DialogAcceptedByOtherEvent: IncomingEvent {
    var dialogId: String
}

struct UserEnterStreamEvent: IncomingEvent {
    let name: String
}

struct UserLeaveStreamEvent: IncomingEvent {
    let name: String
}

struct MessageWasRead: IncomingEvent {
    var dialogId: String
}

protocol OutcomingEvent {
    var eventName: SocketEvent { get set }
}

struct AcceptDialogEvent: OutcomingEvent {
    var eventName: SocketEvent = SocketEvent.socketAcceptDialog
    var userId: String
    var dialogId: String
}

struct ReadAllMessagesEvent: OutcomingEvent {
    var eventName: SocketEvent = SocketEvent.socketReadAllMessages
    var dialogId: String
}

struct EnterSocketEvent: OutcomingEvent {
    var eventName: SocketEvent = SocketEvent.socketConnectTo
    var userId: String
}

struct EnterDialogEvent: OutcomingEvent {
    var eventName: SocketEvent = SocketEvent.socketEnterDialog
    var dialogId: String
}

struct DeleteDialogEvent: OutcomingEvent {
    var eventName: SocketEvent = SocketEvent.socketDeleteDialog
    var userId: String
    var dialogId: String
}

struct MarkSpamDialogEvent: OutcomingEvent {
    var eventName: SocketEvent = SocketEvent.socketMarkSpamDialog
    var userId: String
    var dialogId: String
}

struct SendMessageEvent: OutcomingEvent {
    var eventName: SocketEvent = SocketEvent.socketSendMessage
    var message: SocketMessage
}

struct StreamFinishedEvent: OutcomingEvent {
    var eventName: SocketEvent = SocketEvent.socketStreamFinished
    var dialogId: String
}

struct ClientEnteredDialog: IncomingEvent {
    var dialogId: String
    var userId: Int?
}

struct ClientLeftDialog: IncomingEvent {
    var dialogId: String
    var userId: Int?
}

struct DeleteMessageEvent: OutcomingEvent {
    var eventName: SocketEvent = SocketEvent.socketDeleteMessage
    var dialogId: String
    var messageId: String
}

struct DeletedMessageEvent: IncomingEvent {
    var dialogId: String
    var messageId: String
}

struct PutInCartEvent: OutcomingEvent {
    var eventName: SocketEvent = SocketEvent.socketSetPutInCart
    var dialogId: String
    var putInCart: String
    var barcode: String
}

struct PutInCartUpdatedEvent: IncomingEvent {
    var dialogId: String
    var putInCart: String
    var barcode: String?
}

// Draws Event Struct
struct DrawingStatusEvent: IncomingEvent {
    var isDraw: Bool
    var dialogId: String
}

struct DotDrawedEvent: IncomingEvent {
    var dot: Dot
    var dialogId: String
}

struct ReturnRequestEvent: OutcomingEvent {
    var eventName: SocketEvent = SocketEvent.returnDialog
    var dialogId: String
    var requestReturnedText: String
}

struct SetAppointment: OutcomingEvent {
    var eventName: SocketEvent = SocketEvent.setAppointment
    var appointment: Appointment
}

struct AppointmentUpdate: IncomingEvent {
    var appointment: Appointment
}

struct ChatTimeStatistic: OutcomingEvent {
    var eventName: SocketEvent = SocketEvent.updateWorkerTimeInDialog
    
    var dialogId: String
    var timeMs: Int
}

struct DeleteDialogs: OutcomingEvent {
    var eventName: SocketEvent = SocketEvent.deleteDialogsArray
    
    let dialogIds: [String]
}

enum VideoRequestStatus: String, Codable {
    case ON
    case OFF
    case PENDING
    case DECLINED
}

struct VideoRequest: OutcomingEvent {
    var eventName: SocketEvent = SocketEvent.videoRequest
    
    let dialogId: String
    let status: VideoRequestStatus
}

struct VideoRequestIncoming: IncomingEvent {
    let dialogId: String
    let status: VideoRequestStatus
}

struct StreamStarted: OutcomingEvent {
    var eventName: SocketEvent = SocketEvent.sendStreamStarted
    
    let dialogId: String
}

struct SetSubtitlesStatus: OutcomingEvent {
    var eventName: SocketEvent = SocketEvent.setSubtitlesStatus
    
    let dialogId: String
    let status: String
    let streamName: String?
}

struct SendSubtitles: OutcomingEvent {
    var eventName: SocketEvent = SocketEvent.sendSubtitles
    
    let text: String
    let dialogId: String
}

struct SubtitlesRequested: IncomingEvent {
    let dialogId: String
}

struct CancelSubtitles: IncomingEvent {
    let dialogId: String
}

//
// Created by Pavel Kuhayeu on 9/26/19.
// Copyright (c) 2019 Eyezon. All rights reserved.
//

import Foundation
import SocketIO
import RxSwift
import RxCocoa
import SwiftyJSON

// swiftlint:disable type_body_length
// swiftlint:disable file_length
class Socket {
    
    static let shared = Socket()
    
    private var _events = BehaviorRelay<IncomingEvent?>.init(value: nil)
    public var events: Observable<IncomingEvent>
    
    private var disposeBag = DisposeBag()
    private var socketIo: SocketIOClient!
    private var manager: SocketManager!
    var disconnectByLogout = false
    var currentStatus: SocketIOStatus {
        return socketIo.status
    }
    var alreadyAccepted: (() -> Void)?
    
    private init() {
        events = _events
            .asObservable()
            .flatMap({ _event -> Observable<IncomingEvent> in
                guard let event = _event else {
                    return Observable.empty()
                }
                return Observable.just(event)
            })
            .share(replay: 1)
        self.configureManager()
        NotificationCenter.default.addObserver(self, selector: #selector(willEnterForeground),
                                               name: UIApplication.willEnterForegroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(didEnterBackground),
                                               name: UIApplication.didEnterBackgroundNotification, object: nil)
    }
    
    @objc
    private func willEnterForeground() {
        guard UserStore.shared.user.value != nil else {
            return
        }
        configureManager()
        socketIo.connect()
    }
    
    @objc
    private func didEnterBackground() {
        guard UserStore.shared.user.value != nil else {
            return
        }
        socketIo.disconnect()
        socketIo.removeAllHandlers()
    }
    
    func configureManager() {
        var socketUrl: URL
        var config = SocketIOClientConfiguration(arrayLiteral: .log(true))
        if WidgetVersionManager.shared.isNewWidget {
            socketUrl =  URL(string: "\(apiUrl)")!
            config.insert(.path("/rest/ws"))
        } else {
            socketUrl = URL(string: "\(BASE_HOST)")!
            config.insert(.compress)
            config.insert(.forceWebsockets(true))
            config.insert(.version(.two))
        }
        manager = SocketManager(socketURL: socketUrl, config: config)
        socketIo = manager.defaultSocket
        if WidgetVersionManager.shared.isNewWidget {
            registerNewCalbacks()
        } else {
            registerCallbacks()
        }
    }
    
    // swiftlint:disable cyclomatic_complexity
    // swiftlint:disable function_body_length
    func registerCallbacks() {
        socketIo.removeAllHandlers()
        socketIo.once(clientEvent: SocketClientEvent.connect, callback: { [weak self] _, _ in
            guard let `self` = self, let socket = self.socketIo else {
                return
            }
            socket.onAny { event in
                print(event.event)
            }
            socket.on(clientEvent: .error) { [weak self] (data, _) in
                guard let `self` = self else {
                    return
                }
                if let message = data.first as? String, message != "OK" {
                    self.alreadyAccepted?()
                } else {
                    self.disconnect()
                }
            }
            
            socket.on(SocketEvent.socketMessageReceived.rawValue, callback: { data, _ in
                do {
                    if let dict = data[0] as? [String: Any] {
                        let json = JSON(dict)
                        let newMessage = try JSONDecoder().decode(Dialog.self, from: try json.rawData())
                        self._events.accept(NewMessageEvent(dialog: newMessage))
                    } else {
                        return
                    }
                } catch let error {
                    print(error)
                    return
                }
            })
            socket.on(SocketEvent.socketNewMessage.rawValue, callback: { data, _ in
                do {
                    if let dict = data[0] as? [String: Any] {
                        let json = JSON(dict)
                        let newMessage = try JSONDecoder().decode(Message.self, from: try json.rawData())
                        self._events.accept(NewChatMessageEvent(message: newMessage))
                    } else {
                        return
                    }
                } catch let error {
                    print(error)
                    return
                }
            })
            socket.on(SocketEvent.socketMessageWasRead.rawValue) { (data, _) in
                if let dialogId = data[0] as? String {
                    self._events.accept(MessageWasRead(dialogId: dialogId))
                }
            }
            socket.on(SocketEvent.socketReceiveStreamMessage.rawValue, callback: { data, _ in
                do {
                    if let dict = data[0] as? [String: Any] {
                        let json = JSON(dict)
                        let message = try JSONDecoder().decode(Message.self, from: try json.rawData())
                        self._events.accept(ReceivedOnStreamEvent(message: message))
                    } else {
                        return
                    }
                } catch let error {
                    print(error)
                    return
                }
            })
            socket.on(SocketEvent.socketNewDialog.rawValue, callback: { data, _ in
                do {
                    if let dict = data[0] as? [String: Any] {
                        let json = JSON(dict)
                        let newRequest = try JSONDecoder().decode(Dialog.self, from: try json.rawData())
                        self._events.accept(NewRequestEvent(request: newRequest))
                    } else {
                        return
                    }
                } catch let error {
                    print(error)
                    return
                }
            })
            socket.on(SocketEvent.socketDialogDeleted.rawValue, callback: { data, _ in
                if let dialogId = data[0] as? String {
                    self._events.accept(DeletedDialogEvent(dialogId: dialogId))
                }
            })
            socket.on(SocketEvent.socketDeletedMessage.rawValue) { (data, _) in
                do {
                    if let dict = data[0] as? [String: Any] {
                        let json = JSON(dict)
                        let deletedMessageEvent = try JSONDecoder().decode(DeleteMessagePayload.self, from: try json.rawData())
                        self._events.accept(DeletedMessageEvent(dialogId: deletedMessageEvent.dialogId, messageId: deletedMessageEvent.messageId))
                    } else {
                        return
                    }
                } catch let error {
                    print(error)
                    return
                }
            }
            socket.on(SocketEvent.socketAcceptedDialog.rawValue, callback: { data, _ in
                if let data = data[0] as? [String: Any], let dialogId = data["dialogId"] as? String, let isSucceed = data["isSucceed"] as? Bool {
                    self._events.accept(DialogAcceptedEvent(dialogId: dialogId, isSucceed: isSucceed))
                }
            })
            socket.on(SocketEvent.socketDialogAccepted.rawValue, callback: { (data, _) in
                if let dialogId = data[0] as? String {
                    self._events.accept(DialogAcceptedByOtherEvent(dialogId: dialogId))
                }
            })
            socket.on(SocketEvent.clientLeftDialog.rawValue) { (data, _) in
                if let dict = data[0] as? [String: Any], let dialogId = dict["dialogId"] as? String {
                    self._events.accept(ClientLeftDialog(dialogId: dialogId))
                }
            }
            socket.on(SocketEvent.socketPutInCartUpdated.rawValue) { (data, _) in
                do {
                    if let dict = data[0] as? [String: Any] {
                        let json = JSON(dict)
                        let putInCartUpdated = try JSONDecoder().decode(PutInCartPayload.self, from: try json.rawData())
                        self._events.accept(PutInCartUpdatedEvent(dialogId: putInCartUpdated.dialogId, putInCart: putInCartUpdated.putInCart, barcode: putInCartUpdated.barcode))
                    }
                } catch {
                    print(error)
                }
                
            }
            socket.on(SocketEvent.clientEnteredDialog.rawValue) { (data, _) in
                if let dict = data[0] as? [String: Any], let dialogId = dict["dialogId"] as? String {
                    self._events.accept(ClientEnteredDialog(dialogId: dialogId))
                }
            }
            self.subscribeOnDrawEvents(client: socket)
            if let user = UserStore.shared.user.value {
                Socket.shared.emit(event: EnterSocketEvent(userId: user._id))
            }
        })
    }
    // swiftlint:enable cyclomatic_complexity
    
    func subscribeOnDrawEvents(client: SocketIOClient) {
        client.on(SocketEvent.socketUserStartDrawing.rawValue) { [weak self] (data, _) in
            guard let strongSelf = self else {
                return
            }
            guard let json = data[0] as? [String: Any], let dialogId = json["dialogId"] as? String else {
                return
            }
            strongSelf._events.accept(DrawingStatusEvent(isDraw: true, dialogId: dialogId))
        }
        client.on(SocketEvent.socketDotDrawed.rawValue) { [weak self] (data, _) in
            guard let strongSelf = self else {
                return
            }
            guard let json = data[0] as? [String: Any],
                  let data = try? JSONSerialization.data(withJSONObject: json, options: .fragmentsAllowed) else {
                return
            }
            do {
                let dot = try JSONDecoder().decode(Dot.self, from: data)
                strongSelf._events.accept(DotDrawedEvent(dot: dot, dialogId: dot.dialogId ?? ""))
            } catch { }
        }
        client.on(SocketEvent.socketUserEndDrawing.rawValue) { [weak self] (data, _) in
            guard let strongSelf = self else {
                return
            }
            guard let json = data[0] as? [String: Any], let dialogId = json["dialogId"] as? String else {
                return
            }
            strongSelf._events.accept(DrawingStatusEvent(isDraw: false, dialogId: dialogId))
        }
        client.on(SocketEvent.appointmentUpdated.rawValue) { [weak self] (data, _) in
            guard let strongSelf = self else {
                return
            }
            guard let json = data[0] as? [String: Any],
                  let data = try? JSONSerialization.data(withJSONObject: json, options: .fragmentsAllowed) else {
                return
            }
            do {
                let appointment = try JSONDecoder().decode(Appointment.self, from: data)
                strongSelf._events.accept(AppointmentUpdate(appointment: appointment))
            } catch { }
        }
        client.on(SocketEvent.videoRequest.rawValue) { [weak self] data, _ in
            guard let strongSelf = self else {
                return
            }
            guard let json = data[0] as? [String: Any],
                  let data = try? JSONSerialization.data(withJSONObject: json, options: .fragmentsAllowed) else {
                return
            }
            if let videoRequestPayload = try? JSONDecoder().decode(VideoRequestPayload.self, from: data) {
                strongSelf._events.accept(
                    VideoRequestIncoming(dialogId: videoRequestPayload.dialogId, status: videoRequestPayload.status)
                )
            }
        }
        client.on(SocketEvent.subtitlesRequested.rawValue) { [weak self] data, _ in
            guard let strongSelf = self else {
                return
            }
            guard let json = data[0] as? [String: Any],
                  let data = try? JSONSerialization.data(withJSONObject: json, options: .fragmentsAllowed) else {
                return
            }
            if let payload = try? JSONDecoder().decode(SubtitleReqeustedPayload.self, from: data) {
                strongSelf._events.accept(
                    SubtitlesRequested(dialogId: payload.dialogId)
                )
            }
        }
        client.on(SocketEvent.cancelSubtitles.rawValue) { [weak self] data, _ in
            guard let strongSelf = self else {
                return
            }
            guard let json = data[0] as? [String: Any],
                  let data = try? JSONSerialization.data(withJSONObject: json, options: .fragmentsAllowed) else {
                return
            }
            if let payload = try? JSONDecoder().decode(SubtitleCanceledPayload.self, from: data) {
                strongSelf._events.accept(
                    CancelSubtitles(dialogId: payload.dialogId)
                )
            }
        }
    }
    
    func emitStreamEvent(isJoin: Bool, name: String) {
        self._events.accept(isJoin ? UserEnterStreamEvent(name: name) : UserLeaveStreamEvent(name: name))
    }
    
    // swiftlint:disable cyclomatic_complexity
    func emitWithAck(event outcomingEvent: OutcomingEvent, ackCompletion: ((_ ackData: String) -> Void)? = nil) {
        if socketIo.status == .connected {
            let eventName = outcomingEvent.eventName.rawValue
            switch outcomingEvent {
            case let event as SendMessageEvent:
                var json: JSON = JSON()
                do {
                    let jsonData = try JSONEncoder().encode(event.message)
                    json = try JSON(data: jsonData)
                } catch let error {
                    print(error)
                    return
                }
                guard let string = json.rawString() else {
                    return
                }
                socketIo.emitWithAck(eventName, with: [string]).timingOut(after: 0) { (data) in
                    guard let messageId = data.first as? String else {
                        return
                    }
                    ackCompletion?(messageId)
                }
            default:
                break
            }
        }
    }
    
    // swiftlint:disable function_body_length
    func emit(event outcomingEvent: OutcomingEvent, completion: (() -> Void)? = nil) {
        if socketIo.status == SocketIOStatus.connected {
            
            let eventName = outcomingEvent.eventName.rawValue
            
            switch outcomingEvent {
            case let event as StreamStarted:
                guard let data = try? JSONSerialization.data(withJSONObject: ["dialogId": event.dialogId], options: .fragmentsAllowed),
                      let json = try? JSON(data: data) else {
                    return
                }
                guard let string = json.rawString() else {
                    return
                }
                print("!STREAM event \(outcomingEvent.eventName.rawValue)")
                socketIo.emit(event.eventName.rawValue, string) {
                    completion?()
                }
            case let event as SendSubtitles:
                var json = JSON()
                do {
                    let jsonData = try JSONEncoder().encode(
                        SendSubtitlePayload(dialogId: event.dialogId, text: event.text)
                    )
                    json = try JSON(data: jsonData)
                } catch let error {
                    print(error)
                    return
                }
                guard let string = json.rawString() else {
                    return
                }
                socketIo.emit(eventName, string) {
                    completion?()
                }
            case let event as SetSubtitlesStatus:
                var json = JSON()
                do {
                    let jsonData = try JSONEncoder().encode(
                        SetSubtitlesStatusPayload(dialogId: event.dialogId, status: event.status, streamName: event.streamName)
                    )
                    json = try JSON(data: jsonData)
                } catch let error {
                    print(error)
                    return
                }
                guard let string = json.rawString() else {
                    return
                }
                socketIo.emit(eventName, string) {
                    completion?()
                }
            case let event as VideoRequest:
                var json = JSON()
                do {
                    let jsonData = try JSONEncoder().encode(
                        VideoRequestPayload(dialogId: event.dialogId, status: event.status)
                    )
                    json = try JSON(data: jsonData)
                } catch let error {
                    print(error)
                    return
                }
                guard let string = json.rawString() else {
                    return
                }
                socketIo.emit(eventName, string) {
                    completion?()
                }
            case let event as DeleteDialogs:
                var json = JSON()
                do {
                    let jsonData = try JSONEncoder().encode(
                        DeleteDialogsPayload(
                            dialogIds: event.dialogIds
                        )
                    )
                    json = try JSON(data: jsonData)
                } catch let error {
                    print(error)
                    return
                }
                guard let string = json.rawString() else {
                    return
                }
                socketIo.emit(eventName, string) {
                    guard let _completion = completion else {
                        return
                    }
                    _completion()
                }
            case let event as ChatTimeStatistic:
                var json: JSON = JSON()
                do {
                    let jsonData = try JSONEncoder().encode(ChatTimePayload(dialogId: event.dialogId, timeMs: event.timeMs))
                    json = try JSON(data: jsonData)
                } catch let error {
                    print(error)
                    return
                }
                guard let string = json.rawString() else {
                    return
                }
                socketIo.emit(eventName, string) {
                    guard let _completion = completion else {
                        return
                    }
                    _completion()
                }
            case let event as ReturnRequestEvent:
                var json: JSON = JSON()
                do {
                    let jsonData = try JSONEncoder().encode(ReturnRequestPayload(dialogId: event.dialogId, requestReturnedText: event.requestReturnedText))
                    json = try JSON(data: jsonData)
                } catch let error {
                    print(error)
                    return
                }
                guard let string = json.rawString() else {
                    return
                }
                socketIo.emit(eventName, string) {
                    guard let _completion = completion else {
                        return
                    }
                    _completion()
                }
            case let event as PutInCartEvent:
                var json: JSON = JSON()
                do {
                    let jsonData = try JSONEncoder().encode(PutInCartPayload(dialogId: event.dialogId, putInCart: event.putInCart, barcode: event.barcode))
                    json = try JSON(data: jsonData)
                } catch let error {
                    print(error)
                    return
                }
                guard let string = json.rawString() else {
                    return
                }
                socketIo.emit(eventName, string) {
                    guard let _completion = completion else {
                        return
                    }
                    _completion()
                }
            case let event as AcceptDialogEvent:
                var json: JSON = JSON()
                do {
                    let jsonData = try JSONEncoder().encode(AcceptDialogPayload(userId: event.userId, dialogId: event.dialogId))
                    json = try JSON(data: jsonData)
                } catch let error {
                    print(error)
                    return
                }
                guard let string = json.rawString() else {
                    return
                }
                socketIo.emit(eventName, string) {
                    guard let _completion = completion else {
                        return
                    }
                    _completion()
                }
                return
            case let event as StreamFinishedEvent:
                socketIo.emit(eventName, event.dialogId) {
                    guard let _completion = completion else {
                        return
                    }
                    _completion()
                }
            case let event as SendMessageEvent:
                var json: JSON = JSON()
                do {
                    let jsonData = try JSONEncoder().encode(event.message)
                    json = try JSON(data: jsonData)
                } catch let error {
                    print(error)
                    return
                }
                guard let string = json.rawString() else {
                    return
                }
                socketIo.emit(eventName, string) {
                    guard let _completion = completion else {
                        return
                    }
                    _completion()
                }
            case let event as DeleteDialogEvent:
                var json: JSON = JSON()
                do {
                    let jsonData = try JSONEncoder().encode(DeleteDialogPayload(userId: event.userId, dialogId: event.dialogId))
                    json = try JSON(data: jsonData)
                } catch let error {
                    print(error)
                    return
                }
                guard let string = json.rawString() else {
                    return
                }
                socketIo.emit(eventName, string) {
                    guard let _completion = completion else {
                        return
                    }
                    _completion()
                }
            case let event as MarkSpamDialogEvent:
                var json: JSON = JSON()
                do {
                    let jsonData = try JSONEncoder().encode(DeleteDialogPayload(userId: event.userId, dialogId: event.dialogId))
                    json = try JSON(data: jsonData)
                } catch let error {
                    print(error)
                    return
                }
                guard let string = json.rawString() else {
                    return
                }
                socketIo.emit(eventName, string) {
                    guard let _completion = completion else {
                        return
                    }
                    _completion()
                }
            case let event as EnterSocketEvent:
                var item: SocketData
                if WidgetVersionManager.shared.isNewWidget {
                    if let intId = Int(event.userId),
                       let data = try? JSONSerialization.data(withJSONObject: ["userId": intId], options: .fragmentsAllowed),
                       let json = try? JSON(data: data) {
                        item = json.dictionaryObject!
                    } else {
                        item = event.userId
                    }
                } else {
                    item = event.userId
                }
                socketIo.emit(eventName, item) {
                    guard let _completion = completion else {
                        return
                    }
                    _completion()
                }
            case let event as EnterDialogEvent:
                socketIo.emit(eventName, event.dialogId) {
                    guard let _completion = completion else {
                        return
                    }
                    _completion()
                }
            case let event as ReadAllMessagesEvent:
                socketIo.emit(eventName, event.dialogId) {
                    guard let _completion = completion else {
                        return
                    }
                    _completion()
                }
            case let event as DeleteMessageEvent:
                var json: JSON = JSON()
                do {
                    let jsonData = try JSONEncoder().encode(DeleteMessagePayload(dialogId: event.dialogId, messageId: event.messageId))
                    json = try JSON(data: jsonData)
                } catch let error {
                    print(error)
                    return
                }
                guard let string = json.rawString() else {
                    return
                }
                socketIo.emit(eventName, string) {
                    completion?()
                }
            case let event as SetAppointment:
                var json: JSON = JSON()
                do {
                    let jsonData = try JSONEncoder().encode(event.appointment)
                    json = try JSON(data: jsonData)
                } catch let error {
                    print(error)
                    return
                }
                guard let string = json.rawString() else {
                    return
                }
                socketIo.emit(eventName, string) {
                    completion?()
                }
            default:
                return
            }
        } else if socketIo.status != .connecting {
            self.socketIo.setReconnecting(reason: "need_reconnect")
            if let user = UserStore.shared.user.value {
                Socket.shared.emit(event: EnterSocketEvent(userId: user._id))
                guard let _completion = completion else {
                    return
                }
                _completion()
            }
        }
    }
    
    func enterSocketEmit() {
        if let user = UserStore.shared.user.value {
            Socket.shared.emit(event: EnterSocketEvent(userId: user._id))
        }
    }
    
    func connect() {
        if socketIo.status == SocketIOStatus.notConnected || socketIo.status == SocketIOStatus.disconnected {
            socketIo.connect()
        }
    }
    
    func disconnect() {
        if socketIo.status == SocketIOStatus.connected || socketIo.status == SocketIOStatus.connecting {
            socketIo.disconnect()
        }
    }
}

extension Socket {
    func registerNewCalbacks() {
        socketIo.removeAllHandlers()
        socketIo.once(clientEvent: SocketClientEvent.connect, callback: { [weak self] _, _ in
            guard let self, let socket = self.socketIo else {
                return
            }
            socket.onAny { event in
#if DEBUG
                if let data = event.items?.first {
                    print("🌍 SOCKET EVENT: \(event.event) \n⚙️ Body:\n\(data)\n")
                } else {
                    print("🌍 SOCKET EVENT: \(event.event)")
                }
#endif
            }
            socket.on(clientEvent: .error) { [weak self] (data, _) in
                guard let `self` = self else {
                    return
                }
                if let message = data.first as? String, message != "OK" {
                    self.alreadyAccepted?()
                } else {
                    self.disconnect()
                }
            }
            socket.on(IncomingEventName.clientUpdated.rawValue) { data, _ in
                if let payload = Socket.serializePayload(ParticipantUpdatedPayload.self, data: data) {
                    self._events.accept(ClientUpdated(firstName: payload.firstName, lastName: payload.lastName, sessionId: payload.sessionId, id: payload.id))
                }
            }
            socket.on(IncomingEventName.sessionCreated.rawValue) { data, _ in
                if let payload = Socket.serializePayload(Dialog.self, data: data) {
                    self._events.accept(NewRequestEvent(request: payload))
                } else {
                    print(data)
                }
            }
            socket.on(IncomingEventName.messageReceived.rawValue) { data, _ in
                if let payload = Socket.serializePayload(Message.self, data: data) {
                    self._events.accept(NewChatMessageEvent(message: payload))
                } else if let dialog = Socket.serializePayload(Dialog.self, data: data) {
                    self._events.accept(NewMessageEvent(dialog: dialog))
                } else {
                    print("Unexpected data")
                }
            }
            socket.on(IncomingEventName.twoWayStreamingUpdated.rawValue) { data, _ in
                if let payload = Socket.serializePayload(TwoWayStreamingUpdatedPayload.self, data: data) {
                    let status: VideoRequestStatus = {
                        if payload.userId == UserStore.shared.user.value?.id && payload.enabled == true {
                            return .PENDING
                        }
                        return payload.enabled ? .ON : .OFF
                    }()
                    self._events.accept(
                        VideoRequestIncoming(dialogId: "\(payload.sessionId)", status: status)
                    )
                }
            }
            socket.on(IncomingEventName.messageWasRead.rawValue) { data, _ in
                if let dict = data[0] as? [String: Any], let id = dict["sessionId"] as? Int {
                    self._events.accept(MessageWasRead(dialogId: "\(id)"))
                }
            }
            socket.on(IncomingEventName.sessionEntered.rawValue) { data, _ in
                if let dict = data[0] as? [String: Any],
                   let id = dict["sessionId"] as? Int,
                   let userId = dict["userId"] as? Int {
                    self._events.accept(ClientEnteredDialog(dialogId: "\(id)", userId: userId))
                }
            }
            socket.on(IncomingEventName.sessionLeft.rawValue) { data, _ in
                if let dict = data[0] as? [String: Any],
                   let id = dict["sessionId"] as? Int,
                   let userId = dict["userId"] as? Int {
                    self._events.accept(ClientLeftDialog(dialogId: "\(id)", userId: userId))
                }
            }
            socket.on(IncomingEventName.sessionParticipantStateUpdated.rawValue) { data, _ in
                if let dict = data[0] as? [String: Any],
                   let data = try? JSONSerialization.data(withJSONObject: dict),
                   let payload = try? JSONDecoder().decode(SessionParticipantStateUpdated.self, from: data) {
                    self._events.accept(payload)
                }
            }
            socket.on(IncomingEventName.sessionDeleted.rawValue) { data, _ in
                if let dict = data[0] as? [String: Any], let id = dict["sessionId"] as? Int {
                    self._events.accept(DeletedDialogEvent(dialogId: "\(id)"))
                }
            }
            socket.on(IncomingEventName.putInCart.rawValue) { data, _ in
                if let payload = Socket.serializePayload(NewPutInCartPayload.self, data: data),
                   let sessionId = payload.sessionId,
                   let status = payload.putInCartStatus {
                    self._events.accept(
                        PutInCartUpdatedEvent(
                            dialogId: "\(sessionId)",
                            putInCart: status,
                            barcode: payload.sku ?? ""
                        )
                    )
                }
            }
            socket.on(IncomingEventName.sessionAccepted.rawValue) { data, _ in
                if let payload = Socket.serializePayload(SessionAcceptedPayload.self, data: data) {
                    self._events.accept(
                        DialogAcceptedEvent(
                            dialogId: "\(payload.sessionId)",
                            userId: "\(payload.userId ?? 0)",
                            isSucceed: true
                        )
                    )
                }
            }
            socket.on(IncomingEventName.subtitlesUpdated.rawValue) { data, _ in
                if let payload = Socket.serializePayload(SubtitlesUpdatedPayload.self, data: data) {
                    if payload.enabled, payload.userId != UserStore.shared.user.value?.id {
                        self._events.accept(
                            SubtitlesRequested(dialogId: "\(payload.sessionId)")
                        )
                    } else if !payload.enabled, payload.userId != UserStore.shared.user.value?.id {
                        self._events.accept(
                            CancelSubtitles(dialogId: "\(payload.sessionId)")
                        )
                    }
                }
            }
            socket.on(IncomingEventName.drawStarted.rawValue) { data, _ in
                if let payload = Socket.serializePayload(DotStarted.self, data: data) {
                    self._events.accept(payload)
                }
            }
            socket.on(IncomingEventName.dotDrawn.rawValue) { data, _ in
                if let payload = Socket.serializePayload(DotDrawn.self, data: data) {
                    self._events.accept(payload)
                }
            }
            socket.on(IncomingEventName.drawEnded.rawValue) { data, _ in
                if let payload = Socket.serializePayload(DotEnded.self, data: data) {
                    self._events.accept(payload)
                }
            }
            socket.on(IncomingEventName.personalDataAccepted.rawValue) { data, _ in
                if let payload = Socket.serializePayload(PersonalDataAccepted.self, data: data) {
                    self._events.accept(payload)
                }
            }
            socket.on(IncomingEventName.personalDataDeclined.rawValue) { data, _ in
                if let payload = Socket.serializePayload(PersonalDataDeclined.self, data: data) {
                    self._events.accept(payload)
                }
            }
            if let user = UserStore.shared.user.value {
                Socket.shared.emitNew(payload: EnterSocketPayload(userId: Int(user.id!)), completion: { })
            }
        })
    }
    
    static func serializePayload<T: Codable>(_ type: T.Type, data: [Any]) -> T? {
        guard let json = data[0] as? [String: Any],
              let data = try? JSONSerialization.data(withJSONObject: json, options: .fragmentsAllowed) else {
            return nil
        }
        if let payload = try? JSONDecoder().decode(T.self, from: data) {
            return payload
        }
        return nil
    }
    
    func emitNew(payload: EmitableData, completion: @escaping EmptyAction) {
#if DEBUG
        print("---EMIT SOCKET---\n\n🌍 EVENT:\n\(payload.eventName) \n⚙️ Body:\n\(payload.parameters)\n")
#endif
        socketIo.emitWithAck(payload.eventName, payload.parameters).timingOut(after: 0) { socketData in
            guard let json = socketData[0] as? [String: Any],
                  let data = try? JSONSerialization.data(withJSONObject: json, options: .fragmentsAllowed),
                  let model = try? JSONDecoder().decode(AckModel.self, from: data),
                  model.message == "OK" else {
                // completion()
                return
            }
            
            if model.message == "OK" {
                completion()
            }
        }
    }
    
    func emitWithoutAck(payload: EmitableData, completion: @escaping EmptyAction) {
#if DEBUG
        print("---EMIT SOCKET---\n\n🌍 EVENT:\n\(payload.eventName) \n⚙️ Body:\n\(payload.parameters)\n")
#endif
        socketIo.emit(payload.eventName, payload.parameters) {
            completion()
        }
    }
    
    func emitWithResponse<T: Codable>(
        _ type: T.Type,
        payload: EmitableData,
        ackAction: ((T) -> Void)? = nil,
        errorAction: EmptyAction? = nil
    ) {
#if DEBUG
        print("---SOCKET---\n\n🌍 EVENT:\n\(payload.eventName) \n⚙️ Body:\n\(payload.parameters)\n")
#endif
        socketIo.emitWithAck(payload.eventName, payload.parameters).timingOut(after: 0) { socketData in
            if let payload = Socket.serializePayload(T.self, data: socketData) {
                ackAction?(payload)
            } else {
                errorAction?()
            }
        }
    }
}

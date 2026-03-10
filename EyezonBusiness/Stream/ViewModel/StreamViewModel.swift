//
//  StreamViewModel.swift
//  EyezonBusiness
//
//  Created by Pavel Kuhayeu on 9/10/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//
// swiftlint:disable file_length
import Foundation
import RxSwift
import RxCocoa
import RxDataSources
import AVFoundation

typealias Stream = (fpwcsStream: FPWCSApi2Stream, streamStatus: kFPWCSStreamStatus)
typealias Session = (fpwcsSession: FPWCSApi2Session, sessionStatus: kFPWCSSessionStatus)

enum UIEvent {
    case initial
    case reload
    case speaks(String)
    case micOff
    case streamTypeChanged
    case userEnteredStream
    case clientDidConnect
    case clientDidDisconnect
    case clientVideoRequest(VideoRequestStatus)
    case barcodeCartEmitted
    case barcodeCartAccepted
    case barcodeCardDeclined
    case subtitlesRequested
    case subtitlesCanceled
    case prepareDot
    case dotDrawned(position: CGPoint)
    case hideDrawnedDot
    case personalDataRequestAccepted
    case personalDataRequestDeclined
}

// swiftlint:disable type_body_length
class StreamViewModel {
    
    private let disposeBag = DisposeBag()
    
    private var _streams = BehaviorRelay<Stream?>.init(value: nil)
    public var streams: Observable<Stream>
    
    private var _session = BehaviorRelay<Session?>.init(value: nil)
    public var session: Observable<Session>
    
    private var _messages = BehaviorRelay<[AnimatableSectionModel<String, StreamMessageCellModel>]>.init(value: [])
    private var _errors = BehaviorRelay<HTTPSService.API?>.init(value: nil)
    private var _bitrate = BehaviorRelay<(bitrate: Bitrate, isTimer: Bool)?>.init(value: nil)
    
    public var messages: Observable<[AnimatableSectionModel<String, StreamMessageCellModel>]>
    public var errors: Observable<HTTPSService.API>
    private var dialogId: String! {
        return dialog._id
    }
    private var profileApi: ProfileApiProtocol = ProfileApi.shared
    var dialog: Dialog
    private var streamOptions: FPWCSApi2StreamOptions?
    private var roomManager: FPWCSApi2RoomManager!
    private var room: FPWCSApi2Room!
    private var streamSession: FPWCSApi2Session!
    private var publishStream: FPWCSApi2Stream!
    private var stream: Stream?
    private var bitrateTimer: Timer?
    private var drawService: DrawService?
    private var names: [String: String] = [:]
    private var uiEvents = BehaviorRelay<UIEvent>(value: .initial)
    private var rawMessages: [Message] = []
    private weak var preview: RTCMTLVideoView?
    private weak var clientPreview: RTCMTLVideoView?
    private var clientParticipant: FPWCSApi2RoomParticipant?
    private var clientAccepted = false
    private var detectedBarcode = ""
    private lazy var recognizeService: RecognitionService = {
        return RecognitionService()
    }()
    private var subtitles = false
    
    var streamMayStart = BehaviorRelay<Bool?>(value: nil)
    var bitrate: Observable<(bitrate: Bitrate, isTimer: Bool)?>
    var isPutInCartEnabled: BehaviorRelay<Bool> = BehaviorRelay<Bool>.init(value: true)
    var putInCartStatus: BehaviorRelay<String> = BehaviorRelay<String>.init(value: "READY")
    var usersInGroup: [UserInGroup] = []
    var uiEventsObservable: Observable<UIEvent> {
        uiEvents.asObservable().share(replay: 1)
    }
    var usersCount = 0
    var isFrontalCamera = false
    var isBadQuality = false
    var badConnectionCount = 0
    /// Eyezon 2.0 props
    private var streamName = ""
    private var isSubtitlesOn = false
    private var dotTimer: Timer?
    var currentStreamId: Int?
    var personalDataRequestAvailable = BehaviorRelay<Bool>.init(value: true)
    private var someoneEntered = false
    // swiftlint:disable cyclomatic_complexity function_body_length
    init(_ streamPreview: RTCMTLVideoView, _ chat: Dialog, drawView: DrawView? = nil, clientPreview: RTCMTLVideoView) {
        if let view = drawView {
            self.drawService = DrawService(drawView: view)
        }
        self.dialog = chat
        messages = _messages.asObservable().share(replay: 1)
        bitrate = _bitrate.asObservable().share(replay: 1)
        errors = _errors
            .asObservable()
            .flatMap({ (err) -> Observable<HTTPSService.API> in
                guard let _err = err else {
                    return Observable.empty()
                }
                return Observable.just(_err)
            })
            .share(replay: 1)
        
        streams = _streams
            .asObservable()
            .flatMap({ (err) -> Observable<Stream> in
                guard let _err = err else {
                    return Observable.empty()
                }
                
                print(_err)
                return Observable.just(_err)
            })
            .share(replay: 1)
        
        session = _session
            .asObservable()
            .flatMap({ (err) -> Observable<Session> in
                guard let _err = err else {
                    return Observable.empty()
                }
                
                print(_err)
                return Observable.just(_err)
            })
            .share(replay: 1)
        
        Socket.shared.events.observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] event in
                guard let strongSelf = self else { return }
                switch event {
                case is ClientUpdated:
                    guard let event = event as? ClientUpdated, "\(event.sessionId)" == strongSelf.dialogId else {
                        return
                    }
                    if let index = strongSelf.dialog.sessionParticipants?.firstIndex(where: { $0.userId == event.id }) {
                        strongSelf.dialog.sessionParticipants?[index].userFirstName = event.firstName
                        strongSelf.dialog.sessionParticipants?[index].userLastName = event.lastName
                    } else {
                        if strongSelf.dialog.sessionParticipants == nil {
                            strongSelf.dialog.sessionParticipants = [
                                Participant(
                                    sessionId: event.sessionId,
                                    userLastName: event.lastName,
                                    userFirstName: event.firstName,
                                    userId: event.id,
                                    type: .CLIENT,
                                    online: true,
                                    state: .opened
                                )
                            ]
                        }
                    }
                    if !strongSelf.usersInGroup.contains(where: { $0.name == event.firstName }) {
                        strongSelf.usersInGroup.removeAll(where: { $0.name.isEmpty })
                        strongSelf.dialog.client = "\(event.id)"
                        strongSelf.usersInGroup.append(
                            .init(
                                name: event.firstName ?? "",
                                isOwner: "\(event.id)" == strongSelf.dialog.client
                            )
                        )
                    }
                case is NewChatMessageEvent:
                    guard let event = event as? NewChatMessageEvent else {
                        return
                    }
                    let dialogId = event.message.dialog ?? String(event.message.sessionParticipant?.sessionId ?? 0)
                    guard dialogId == strongSelf.dialogId, !strongSelf._messages.value.isEmpty else {
                        return
                    }
                    if WidgetVersionManager.shared.isNewWidget,
                       event.message.highlight == .guestJoined {
                        strongSelf.loadData {
                            strongSelf.uiEvents.accept(.streamTypeChanged)
                        }
                        return
                    }
                    if let highlight = event.message.highlight,
                       highlight.isPersonalDataHiglights,
                       WidgetVersionManager.shared.isNewWidget {
                        return
                    }
                    if  WidgetVersionManager.shared.isNewWidget,
                        strongSelf.someoneEntered {
                        if let participant = event.message.sessionParticipant {
                            if let name = strongSelf.names["\(participant.userId)"],
                               !name.isEmpty {
                                strongSelf.names["\(participant.userId)"] = participant.name
                            } else if strongSelf.names["\(participant.userId)"] == nil {
                                strongSelf.names["\(participant.userId)"] = participant.name
                            }
                            if !strongSelf.usersInGroup.contains(where: { $0.name == participant.name }) {
                                strongSelf.usersInGroup.append(UserInGroup(name: participant.name, isOwner: false))
                            } else if strongSelf.usersInGroup.contains(where: { $0.name == participant.name }) {
                                if let index = strongSelf.usersInGroup.firstIndex(where: { $0.name == participant.name }) {
                                    let user = UserInGroup(name: participant.name, isOwner: false)
                                    strongSelf.usersInGroup[index] = user
                                }
                            }
                        }
                        strongSelf.someoneEntered = false
                    }
                    var items = strongSelf._messages.value[0].items
                    items.append(StreamMessageCellModel.TextMessage(event.message))
                    
                    let hasSuccessCart = items.contains(where: { $0.message.highlight == .success })
                    if hasSuccessCart {
                        strongSelf.isPutInCartEnabled.accept(false)
                    } else {
                        let hasFail = items.contains(where: { $0.message.highlight == .fail })
                        if hasFail {
                            strongSelf.isPutInCartEnabled.accept(true)
                        }
                    }
                    if event.message.highlight != .fail && event.message.highlight != .success && event.message.highlight != .streamerRequest {
                        strongSelf._messages.accept([
                            AnimatableSectionModel(model: strongSelf._messages.value[0].model, items: items)
                        ])
                    }
                case is NewMessageEvent:
                    guard let dialog = (event as? NewMessageEvent)?.dialog, dialog._id == strongSelf.dialogId else {
                        return
                    }
                    // Possible spam from this thing
                    strongSelf.loadData()
                    strongSelf.uiEvents.accept(.streamTypeChanged)
                case is ReceivedOnStreamEvent:
                    guard let message = (event as? ReceivedOnStreamEvent)?.message,
                          message.dialog == strongSelf.dialogId, !strongSelf._messages.value.isEmpty else {
                        return
                    }
                    var items = strongSelf._messages.value[0].items
                    items.append(StreamMessageCellModel.TextMessage(message))
                    
                    let hasSuccessCart = items.contains(where: { $0.message.highlight == .success })
                    if hasSuccessCart {
                        strongSelf.isPutInCartEnabled.accept(false)
                    } else {
                        let hasFail = items.contains(where: { $0.message.highlight == .fail })
                        if hasFail {
                            strongSelf.isPutInCartEnabled.accept(true)
                        }
                    }
                    strongSelf._messages.accept([
                        AnimatableSectionModel(model: strongSelf._messages.value[0].model, items: items)
                    ])
                case is UserEnterStreamEvent:
                    guard let name = (event as? UserEnterStreamEvent)?.name else {
                        return
                    }
                    strongSelf.uiEvents.accept(.userEnteredStream)
                    strongSelf.userEnteredStream(with: name)
                case is UserLeaveStreamEvent:
                    guard let name = (event as? UserLeaveStreamEvent)?.name else {
                        return
                    }
                    strongSelf.userLeavedStream(with: name)
                case is PutInCartUpdatedEvent:
                    guard let event = event as? PutInCartUpdatedEvent else {
                        return
                    }
                    if WidgetVersionManager.shared.isNewWidget {
                        if event.putInCart == PutInCart.accepted.rawValue {
                            strongSelf.uiEvents.accept(.barcodeCartAccepted)
                            strongSelf.loadData()
                        } else if event.putInCart == PutInCart.declined.rawValue {
                            strongSelf.uiEvents.accept(.barcodeCardDeclined)
                        } else if event.putInCart == PutInCart.requested.rawValue {
                            
                        } else if event.putInCart.isEmpty {
                            strongSelf.loadData()
                        }
                        strongSelf.putInCartStatus.accept(event.putInCart)
                        return
                    }
                    if event.putInCart.isEmpty || event.putInCart == PutInCart.accepted.rawValue {
                        strongSelf.loadData()
                    }
                    if event.barcode == nil || (event.barcode?.isEmpty ?? false) {
                        strongSelf.putInCartStatus.accept(event.putInCart)
                    }
                    if event.barcode != nil, !(event.barcode?.isEmpty ?? false) {
                        if event.putInCart == PutInCart.accepted.rawValue {
                            strongSelf.uiEvents.accept(.barcodeCartAccepted)
                            strongSelf.detectedBarcode = ""
                        } else if event.putInCart == PutInCart.declined.rawValue {
                            strongSelf.detectedBarcode = ""
                            strongSelf.uiEvents.accept(.barcodeCardDeclined)
                        } else if event.putInCart.isEmpty {
                            strongSelf.detectedBarcode = ""
                            strongSelf.uiEvents.accept(.barcodeCardDeclined)
                        }
                    }
                case is DotDrawedEvent:
                    guard let drawEvent = event as? DotDrawedEvent, strongSelf.dialogId == drawEvent.dialogId else {
                        return
                    }
                    strongSelf.drawService?.addPoints(points: [drawEvent.dot.convertToDrawPoint()])
                case is DrawingStatusEvent:
                    guard let drawEvent = event as? DrawingStatusEvent, strongSelf.dialogId == drawEvent.dialogId else {
                        return
                    }
                    if drawEvent.isDraw {
                        strongSelf.drawService?.points.removeAll()
                    } else {
                        let lastIndex = (strongSelf.drawService?.points.count ?? 0) - 1
                        if lastIndex > 0 { strongSelf.drawService?.points[lastIndex].isSkip = true }
                        strongSelf.drawService?.beginDraw()
                    }
                case is VideoRequestIncoming:
                    guard let event = event as? VideoRequestIncoming, strongSelf.dialogId == event.dialogId else {
                        return
                    }
                    strongSelf.clientAccepted = event.status == .ON
                    strongSelf.uiEvents.accept(.clientVideoRequest(event.status))
                case let event as SubtitlesRequested:
                    guard event.dialogId == strongSelf.dialogId else {
                        return
                    }
                    strongSelf.uiEvents.accept(.subtitlesRequested)
                case let event as CancelSubtitles:
                    guard event.dialogId == strongSelf.dialogId else {
                        return
                    }
                    strongSelf.uiEvents.accept(.subtitlesCanceled)
                case let event as DotStarted:
                    guard event.sessionId == strongSelf.dialog.id else {
                        return
                    }
                    strongSelf.uiEvents.accept(.prepareDot)
                case let event as DotDrawn:
                    guard event.sessionId == strongSelf.dialog.id else {
                        return
                    }
                    if strongSelf.dotTimer != nil {
                        strongSelf.uiEvents.accept(.hideDrawnedDot)
                    }
                    let validPoint = event.getValidPoint(streamScreenHeight: strongSelf.preview?.frame.height ?? .zero)
                    strongSelf.dotTimer?.invalidate()
                    strongSelf.dotTimer = Timer.scheduledTimer(
                        withTimeInterval: 3.0,
                        repeats: false,
                        block: { [weak self] timer in
                            timer.invalidate()
                            self?.uiEvents.accept(.hideDrawnedDot)
                        }
                    )
                    strongSelf.uiEvents.accept(
                        .dotDrawned(
                            position: validPoint
                        )
                    )
                case let event as DotEnded:
                    guard event.sessionId == strongSelf.dialog.id else {
                        return
                    }
                    //                    strongSelf.uiEvents.accept(.hideDrawnedDot)
                case let event as PersonalDataAccepted:
                    guard event.sessionId == strongSelf.dialog.id else {
                        return
                    }
                    strongSelf.uiEvents.accept(.personalDataRequestAccepted)
                    strongSelf.personalDataRequestAvailable.accept(false)
                case let event as PersonalDataDeclined:
                    guard event.sessionId == strongSelf.dialog.id else {
                        return
                    }
                    strongSelf.uiEvents.accept(.personalDataRequestDeclined)
                case let event as ClientEnteredDialog:
                    guard event.dialogId == strongSelf.dialog._id else {
                        return
                    }
                    strongSelf.someoneEntered = true
                default:
                    return
                }
            }).subscribe().disposed(by: disposeBag)
        self.preview = streamPreview
        self.clientPreview = clientPreview
        streamOptions = getStreamOptions(preview!, dialogId)
                
                loadData()
                }
    
    // swiftlint:enable cyclomatic_complexity
    func onSessionEstablished() {
        guard publishStream == nil else {
            return
        }
        publish()
    }
    
    func onStreamUnpublishedOrFailed(closing: Bool = false) {
        if closing {
            clearRoom()
            return
        }
        roomManager?.disconnect()
        connect { [weak self] in
            self?.startBitrateTimer(initial: true)
        }
    }
    
    private func clearRoom() {
        stopTimer()
        if let rManager = roomManager, let room = room, streamMayStart.value == true {
            // room.leave(nil)
            rManager.disconnect()
            room.unpublish()
            FPWCSApi2.releaseLocalMedia(streamOptions?.display)
            publishStream = nil
            self.room = nil
            streamOptions = nil
            roomManager = nil
        } else {
            // room.leave(nil)
            roomManager?.disconnect()
            room?.unpublish()
            FPWCSApi2.releaseLocalMedia(streamOptions?.display)
            publishStream = nil
            room = nil
            streamOptions = nil
            roomManager = nil
            stream = nil
        }
    }
    
    func onStreamPublishing(stream: FPWCSApi2Stream) {
    }
    
    func connect(
        isSubs: Bool = false,
        withoutDelay: Bool = false,
        errorAction: EmptyAction? = nil,
        completion: @escaping () -> Void
    ) {
        let delay = withoutDelay ? 0.0 : 0.1
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            let roomOptions = FPWCSApi2RoomManagerOptions()
            guard let userId = UserStore.shared.user.value?._id else { return }
            roomOptions.username = userId + "_" + UUID().uuidString
            let streamUrl: String
            if WidgetVersionManager.shared.isNewWidget {
                streamUrl = newStreamUrl
            } else {
                streamUrl = self.dialog.trimdStreamUrl().isEmpty ? streamConnectURL : self.dialog.trimdStreamUrl()
            }
            guard let url = NSURL(string: streamUrl) else { return }
            roomOptions.urlServer = String(format: "%@://%@", url.scheme!, url.host!)
            self.roomManager = try? FPWCSApi2.createRoomManager(roomOptions)
            self.roomManager.on(.fpwcsRoomManagerEventConnected) { [weak self] (_) in
                guard let strongSelf = self else {
                    return
                }
                strongSelf.join(isSubs: isSubs, errorAction: errorAction) {
                    completion()
                }
            }
            UserDefaults(suiteName: "group.eyezon")?.set(String(format: "%@://%@", url.scheme!, url.host!), forKey: "urlServer")
        }
    }
    
    private func join(isSubs: Bool, errorAction: EmptyAction? = nil, onState: (() -> Void)? = nil) {
        let options = FPWCSApi2RoomOptions()
        options.name = dialogId
        room = roomManager.join(options)
        room.onStateCallback { [weak self] (_) in
            guard let strongSelf = self else {
                return
            }
            onState?()
            strongSelf.publish(initialSetting: !isSubs, errorAction: errorAction)
        }
        room.onFailedCallback { (room, _) in
            onState?()
            room?.leave(nil)
        }
        var hasChanged = false
        var alreadyPlayed = false
        room.on(.fpwcsRoomParticipantEventPublished) { [weak self] (_, participant) in
            guard let strongSelf = self else { return }
            guard let participant = participant else {
                return
            }
            if let stream = strongSelf.roomManager?.getSession()?.getStreams()?.first as? FPWCSApi2Stream {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    if strongSelf.roomManager.getSession().getStreams().count > 1,
                       strongSelf.clientAccepted,
                       alreadyPlayed {
                        alreadyPlayed = false
                        strongSelf.uiEvents.accept(.micOff)
                        return
                    } else {
                        var error: NSError?
                        stream.setLoudspeakerStatus(true, withError: &error)
                        
                        if let participantName = strongSelf.names[participant.getName() ?? "userOwner".localizedFromJSON] {
                            strongSelf.uiEvents.accept(.speaks(participantName.isEmpty ? "userOwner".localizedFromJSON : participantName))
                        }
                    }
                }
            }
            if !strongSelf.clientAccepted {
                guard let display = strongSelf.streamOptions?.display else {
                    return
                }
                participant.play(display)
            } else {
                guard let preview = strongSelf.clientPreview, strongSelf.clientAccepted else {
                    return
                }
                strongSelf.clientParticipant = participant
                participant.play(preview)
                if !alreadyPlayed && !hasChanged {
                    alreadyPlayed = true
                    hasChanged = true
                }
            }
        }
        room.on(.fpwcsRoomParticipantEventJoined) { [weak self] (_, participant) in
            guard let strongSelf = self, let participantName = strongSelf.names[participant?.getName() ?? "userOwner".localizedFromJSON] else {
                self?.usersCount += 1
                self?.uiEvents.accept(.clientDidConnect)
                self?.uiEvents.accept(.userEnteredStream)
                self?.userEnteredStream(with: "")
                self?.loadData()
                return
            }
            strongSelf.userEnteredStream(with: participantName)
            strongSelf.usersCount += 1
            if !strongSelf.usersInGroup.contains(where: { $0.name == participantName }),
               !participantName.isEmpty {
                strongSelf.usersInGroup.append(
                    UserInGroup(name: participantName, isOwner: participant?.getName() == strongSelf.dialog.client)
                )
            }
            strongSelf.uiEvents.accept(.clientDidConnect)
            strongSelf.uiEvents.accept(.userEnteredStream)
        }
        room.on(.fpwcsRoomParticipantEventLeft) { [weak self] (_, participant) in
            guard let strongSelf = self, let participantName = strongSelf.names[participant?.getName() ?? "userOwner".localizedFromJSON] else {
                if self?.usersCount != 0 {
                    self?.usersCount -= 1
                    self?.uiEvents.accept(.clientDidDisconnect)
                    self?.userLeavedStream(with: "")
                }
                return
            }
            if strongSelf.usersCount != 0 {
                strongSelf.userLeavedStream(with: participantName)
                strongSelf.usersCount -= 1
                strongSelf.usersInGroup.removeAll(where: { $0.name == participantName })
                strongSelf.uiEvents.accept(.clientDidDisconnect)
            }
        }
        room.onMessageCallback { [weak self] _, message in
            guard let strongSelf = self,
                  let from = message?.from,
                  let participantName = strongSelf.names[from] else {
                return
            }
            if message?.text == "mic_off" {
                strongSelf.uiEvents.accept(.micOff)
            }
        }
    }
    
    func publishStreamManual() {
        guard let stream = self.stream else {
            publish { [weak self] in
                self?.publishStreamManual()
            }
            return
        }
        _streams.accept(stream)
    }
    
    // swiftlint:disable cyclomatic_complexity
    private func publish(initialSetting: Bool = true, errorAction: (() -> Void)? = nil, completion: (() -> Void)? = nil) {
        streamOptions = getStreamOptions(preview!, dialogId)
        guard let pStream = room?.publish(streamOptions?.display, with: streamOptions) else {
            return
        }
        publishStream = pStream
        UserDefaults(suiteName: "group.eyezon")?.set(streamOptions!.name, forKey: "streamContainerName")
        print("!STREAM NAME: \(streamOptions!.name ?? "empty name")")
        
        publishStream?.enableConnectionQualityCalculation(true)
        publishStream?.onConnectionQualityCallback({currentQuality, _, _ in
            self.updateQualityStatus(currentQuality)
        })
        
        publishStream?.on(.fpwcsStreamStatusPublishing) { [weak self] rStream in
            guard let strongSelf = self else {
                return
            }
            guard let stream = rStream else {
                return
            }
            strongSelf.stream = Stream(stream, stream.getStatus())
            if initialSetting {
                strongSelf.cameraSettings()
            }
            if let streamName = stream.getName() {
                strongSelf.streamName = streamName
            }
            print("Recognized STREAM PUBLISHING")
            if WidgetVersionManager.shared.isNewWidget {
                if let userId = UserStore.shared.user.value?.id,
                   let sessionId = strongSelf.dialog.id {
                    let recordsUrl = strongSelf.dialog.trimdPublishingUrl().isEmpty ? recordStreamUrl : strongSelf.dialog.trimdPublishingUrl()
                    // delay on start event
                    DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                        print("STREAM NAME WHEN START STREAM EMITTED: ", strongSelf.streamName)
                        Socket.shared.emitWithResponse(
                            RecordedStream.self,
                            payload: StreamStartPayload(
                                userId: userId,
                                sessionId: sessionId,
                                recordUrl: "\(recordsUrl)/client/records/\(strongSelf.streamName).mp4"
                            ),
                            ackAction: { [weak self] record in
                                self?.currentStreamId = record.id
                                Socket.shared.emitNew(payload: EnterSocketPayload(userId: userId), completion: { })
                            },
                            errorAction: {
                                errorAction?()
                            }
                        )
                    }
                }
            } else {
                Socket.shared.emit(event: StreamStarted(dialogId: strongSelf.dialogId), completion: nil)
            }
            completion?()
            strongSelf._streams.accept(Stream(stream, stream.getStatus()))
        }
        publishStream?.on(.fpwcsStreamStatusUnpublished) { [weak self] rStream in
            guard let strongSelf = self else {
                return
            }
            guard let stream = rStream else {
                return
            }
            if !strongSelf.subtitles {
                strongSelf.onStreamUnpublishedOrFailed(closing: true)
                strongSelf._streams.accept(Stream(stream, stream.getStatus()))
            }
        }
        publishStream?.on(.fpwcsStreamStatusFailed) { [weak self] rStream in
            guard let strongSelf = self else {
                return
            }
            guard let stream = rStream else {
                return
            }
            strongSelf._streams.accept(Stream(stream, stream.getStatus()))
        }
        publishStream?.on(.fpwcsStreamStatusNew) { [weak self] rStream in
            guard let strongSelf = self else {
                return
            }
            guard let stream = rStream else {
                return
            }
            strongSelf._streams.accept(Stream(stream, stream.getStatus()))
        }
        publishStream?.on(.fpwcsStreamStatusPaused) { [weak self] rStream in
            guard let strongSelf = self else {
                return
            }
            guard let stream = rStream else {
                return
            }
            strongSelf._streams.accept(Stream(stream, stream.getStatus()))
        }
        publishStream?.on(.fpwcsStreamStatusPending) { [weak self] rStream in
            guard let strongSelf = self else {
                return
            }
            guard let stream = rStream else {
                return
            }
            strongSelf._streams.accept(Stream(stream, stream.getStatus()))
        }
        publishStream?.on(.fpwcsStreamStatusPlaying) { [weak self] rStream in
            guard let strongSelf = self else {
                return
            }
            guard let stream = rStream else {
                return
            }
            strongSelf._streams.accept(Stream(stream, stream.getStatus()))
        }
        publishStream?.on(.fpwcsStreamStatusResize) { [weak self] rStream in
            guard let strongSelf = self else {
                return
            }
            guard let stream = rStream else {
                return
            }
            strongSelf._streams.accept(Stream(stream, stream.getStatus()))
        }
        publishStream?.on(.fpwcsStreamStatusNotEnoughtBandwidth) { [weak self] rStream in
            guard let strongSelf = self else {
                return
            }
            guard let stream = rStream else {
                return
            }
            strongSelf._streams.accept(Stream(stream, stream.getStatus()))
        }
        publishStream?.on(.fpwcsStreamStatusSnaphotComplete) { [weak self] rStream in
            guard let strongSelf = self else {
                return
            }
            guard let stream = rStream else {
                return
            }
            strongSelf._streams.accept(Stream(stream, stream.getStatus()))
        }
        do {
            try publishStream?.publish()
        } catch let error {
            if let error = error as? NSError {
                print("Recognized STREAM \(error.code) \(error.description) \(error.localizedDescription)")
            }
            print(error.localizedDescription)
        }
    }
    // swiftlint:enable cyclomatic_complexity
    
    private func cameraSettings() {
        if !UserStore.shared.isFrontCameraByDefault {
            publishStream?.switchCamera()
        } else {
            preview?.transform = CGAffineTransform(scaleX: -1, y: 1)
            isFrontalCamera = true
        }
        publishStream?.lockCameraOrientation()
    }
    
    private func getStreamOptions(_ streamPreview: RTCMTLVideoView, _ chatId: String) -> FPWCSApi2StreamOptions {
        let options = FPWCSApi2StreamOptions()
        options.name = chatId
        options.display = streamPreview
        options.record = true
        options.transport = .fpwcsTransportTCP
        let video = FPWCSApi2VideoConstraints()
        FPWCSApi2.getMediaDevices().video.forEach { device in
            guard let mediaDevice = device as? FPWCSApi2MediaDevice else {
                return
            }
            if UserStore.shared.isFrontCameraByDefault && mediaDevice.deviceID.last == "1" {
                video.deviceID = mediaDevice.deviceID
            } else if !UserStore.shared.isFrontCameraByDefault && mediaDevice.deviceID.last == "0" {
                video.deviceID = mediaDevice.deviceID
            }
        }
        video.maxWidth = 576
        video.maxHeight = 768
        let constraints = FPWCSApi2MediaConstraints(audio: !subtitles, videoWidth: 576, videoHeight: 768, videoFps: 24)!
        video.minWidth = constraints.video.minWidth
        video.minHeight = constraints.video.minHeight
        constraints.video = video
        options.constraints = constraints
        
        return options
    }
    
    func socketEvents() -> Observable<IncomingEvent> {
        Socket.shared.events
    }
    
    func emit(socketEvent outcomingEvent: OutcomingEvent) {
        Socket.shared.emit(event: outcomingEvent)
    }
    
    public func loadData(completion: (() -> Void)? = nil) {
        guard let _dialogId = dialogId else {
            return
        }
        profileApi.getMessages(dialogId: _dialogId)
            .asObservable()
            .map({ [weak self] messages -> [Message] in
                var messages = messages
                if WidgetVersionManager.shared.isNewWidget {
                    messages.forEach { message in
                        if let participant = message.sessionParticipant {
                            if self?.dialog.sessionParticipants == nil {
                                self?.dialog.sessionParticipants = [Participant]()
                            }
                            if !(self?.dialog.sessionParticipants?.contains(where: { $0.userId == participant.userId }) ?? true) {
                                self?.dialog.sessionParticipants?.append(participant)
                            }
                        }
                    }
                    if let participants = self?.dialog.sessionParticipants?.filter({ $0.type != .STREAMER }) {
                        self?.dialog.guests = participants.compactMap({ "\($0.userId)" })
                        if let client = participants.first(where: { $0.type == .CLIENT }) {
                            self?.dialog.client = "\(client.userId)"
                        }
                    }
                    let personalDataAvailable = !messages.contains(where: {
                        $0.highlight == .personalDataAccepted || $0.highlight == .personalDataAcceptedWithoutInfo
                    })
                    self?.personalDataRequestAvailable.accept(personalDataAvailable)
                    messages = messages.filter({ !($0.highlight?.isPersonalDataHiglights ?? false) })
                }
                return messages
            })
            .do(onError: { [weak self] error in
                guard let strongSelf = self else { return }
                strongSelf._errors.accept(error as? HTTPSService.API)
            })
            .do(onNext: { [weak self] messages in
                guard let strongSelf = self else { return }
                let hasSuccessCart = messages.contains(where: { $0.highlight == .success })
                strongSelf.isPutInCartEnabled.accept(!hasSuccessCart)
                strongSelf.emit(socketEvent: ReadAllMessagesEvent(dialogId: _dialogId))
                var names = [(String, String)]()
                if WidgetVersionManager.shared.isNewWidget {
                    names = strongSelf.dialog.sessionParticipants?.filter({ $0.type != .STREAMER }).compactMap {
                        ("\($0.userId)", $0.name)
                    } ?? []
                } else {
                    names = messages
                        .filter({ $0.highlight == .guestJoined || $0.highlight == .dialogInvitation })
                        .map({ ($0.user, $0.messageText) })
                }
                let namesDict = names.reduce(into: [String: String]()) { result, element in
                    result.updateValue(element.1, forKey: element.0)
                }
                strongSelf.names = namesDict
                strongSelf.rawMessages = messages.filter({ $0.highlight != .streamerRequest  && $0.highlight != .success && $0.highlight != .fail })
                strongSelf.uiEvents.accept(.reload)
                completion?()
            })
            .catchAndReturn([])
            .map { [weak self] messages -> [AnimatableSectionModel<String, StreamMessageCellModel>] in
                guard let strongSelf = self else { return [] }
                if strongSelf._messages.value.count == 0 {
                    return [
                        AnimatableSectionModel(model: "Сообщения", items: messages.filter { (message: Message) -> Bool in
                            message.attachment == nil && !message.isWorkerRead && message.type == .Stream
                        }
                            .filter { (message: Message) -> Bool in
                                guard let userId = UserStore.shared.user.value?._id else {
                                    return true
                                }
                                return message.user != userId
                            }
                            .map { (message: Message) -> StreamMessageCellModel in
                                StreamMessageCellModel.TextMessage(message)
                            })
                    ]
                } else {
                    let newMessages = messages.filter { message -> Bool in
                        return message.attachment == nil && !message.isWorkerRead && message.type == .Stream
                    }
                    return [
                        AnimatableSectionModel(model: "Сообщения", items: Array(Set(strongSelf._messages.value[0].items + newMessages.filter { (message: Message) -> Bool in
                            guard let userId = UserStore.shared.user.value?._id else {
                                return true
                            }
                            return message.user != userId
                        }.map { (message: Message) -> StreamMessageCellModel in
                            StreamMessageCellModel.TextMessage(message)
                        })).sorted(by: StreamMessageCellModel.sortByDateViceVersa))
                    ]
                }
            }
            .bind(to: _messages)
            .disposed(by: disposeBag)
    }
    
    public func userEnteredStream(with name: String) {
        guard let _dialogId = dialogId else {
            return
        }
        let sectionModels = _messages.value
        
        let message = Message()
        let date = Date().toString()
        message._id = UUID().uuidString
        message.dialog = _dialogId
        message.createdAt = date
        message.updatedAt = date
        if dialog.isCoopChat || !rawMessages.filter({ $0.highlight == .dialogInvitation }).isEmpty {
            message.messageText = "guestJoinedOnStreamTitle".localizedFromJSON.appending(" \(name)")
        } else {
            message.messageText = "clientConnected".localizedFromJSON
        }
        
        if sectionModels.count > 0 {
            var items = sectionModels[0].items
            items.append(StreamMessageCellModel.UserEnteredStream(message))
            _messages.accept([
                AnimatableSectionModel(model: sectionModels[0].model, items: items)
            ])
        }
    }
    
    public func userLeavedStream(with name: String) {
        guard let _dialogId = dialogId else {
            return
        }
        let sectionModels = _messages.value
        
        let message = Message()
        let date = Date().toString()
        message._id = UUID().uuidString
        message.dialog = _dialogId
        message.createdAt = date
        message.updatedAt = date
        
        if dialog.isCoopChat || !rawMessages.filter({ $0.highlight == .dialogInvitation }).isEmpty {
            message.messageText = "guestLeaveOnStreamTitle".localizedFromJSON.appending(" \(name)")
        } else {
            message.messageText = "clientDisconnected".localizedFromJSON
        }
        
        if sectionModels.count >= 1 {
            var items = sectionModels[0].items
            items.append(StreamMessageCellModel.UserLeavedStream(message))
            _messages.accept([
                AnimatableSectionModel(model: sectionModels[0].model, items: items)
            ])
        }
    }
    
    public func switchCameraPosition(completion: () -> Void) {
        guard let currentStream = publishStream else {
            return
        }
        if !isFrontalCamera {
            preview?.transform = CGAffineTransform(scaleX: -1, y: 1)
        } else {
            preview?.transform = .identity
        }
        currentStream.switchCamera()
        isFrontalCamera.toggle()
        completion()
    }
    
    public func toggleFlashlight() -> Bool {
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else {
            return false
        }
        do {
            try device.lockForConfiguration()
            if device.torchMode == .on {
                device.torchMode = .off
            } else {
                try device.setTorchModeOn(level: 1.0)
            }
            device.unlockForConfiguration()
            return device.torchMode == .on
        } catch _ { }
        
        return false
    }
    
    private func updateQualityStatus(_ quality: kFPWCSConnectionQuality) {
        switch quality {
        case .fpwcsConnectionQualityBad:
            isBadQuality = true
            if badConnectionCount == 3 {
                badConnectionCount = 0
            }
            badConnectionCount += 1
        case .fpwcsConnectionQualityGood:
            isBadQuality = false
        case .fpwcsConnectionQualityPerfect:
            isBadQuality = false
        case .fpwcsConnectionQualityUnknown:
            isBadQuality = false
        @unknown default:
            break
        }
    }
    
    func getBitrate(isTimer: Bool = false) {
        guard let mediaSessionId = publishStream?.getID() else {
            return
        }
        //        print(#function, "MEDIA SESSION ID === \(mediaSessionId)")
        let recordsUrl = dialog.trimdPublishingUrl().isEmpty ? publishingStreamURL : dialog.trimdPublishingUrl()
        BitrateService.shared.getBitrateFor(mediaSessionId: mediaSessionId, recordsUrl: recordsUrl)
            .asObservable()
            .observe(on: ConcurrentDispatchQueueScheduler.init(qos: .userInitiated))
            .take(while: {
                $0.videoRate != 0
            })
            .subscribe { [weak self] (bitrate) in
                guard let self = self else {
                    return
                }
                self._bitrate.accept((bitrate, isTimer))
                //                print("CURRENT BITRATE \(bitrate.videoRate)")
                if isTimer == false {
                    self.streamMayStart.accept(bitrate.videoRate > MIN_BITRATE)
                    self.bitrateTimer?.invalidate()
                    self.bitrateTimer = nil
                }
            } onError: { [weak self] (error) in
                guard let self = self else {
                    return
                }
                self._errors.accept(error as? HTTPSService.API)
            }
            .disposed(by: disposeBag)
    }
    
    func startBitrateTimer(initial: Bool = false) {
        bitrateTimer?.invalidate()
        bitrateTimer = nil
        let interval: TimeInterval = initial ? 2 : 2
        bitrateTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] (_) in
            guard let self = self else {
                return
            }
            if initial {
                self.getBitrate()
            } else {
                self.getBitrate(isTimer: true)
            }
        }
    }
    
    private func stopTimer() {
        bitrateTimer?.invalidate()
        bitrateTimer = nil
    }
    
    func emitPutInCart() {
        guard let dialogId = dialogId,
              let user = UserStore.shared.user.value,
              let workerId = UserStore.shared.user.value?._id
        else {
            return
        }
        let putInEvent = PutInCartEvent(dialogId: dialogId, putInCart: PutInCart.streamer.rawValue, barcode: detectedBarcode)
        let socketMessage = SocketMessage()
        socketMessage.userId = user._id
        socketMessage.dialogId = dialogId
        socketMessage.highlight = MessageHighlight.streamerRequest.rawValue
        let newMessage = createEmptyMessage(highlight: .streamerRequest)!
        socketMessage.messageText = newMessage.messageText
        if !detectedBarcode.isEmpty {
            uiEvents.accept(.barcodeCartEmitted)
        }
        if WidgetVersionManager.shared.isNewWidget {
            guard let sessionId = Int(dialogId),
                  let streamId = currentStreamId,
                  let buttonId = dialog.buttonId,
                  let linkId = dialog.linkId else {
                return
            }
            let payload = NewPutInCartEvent(sessionId: sessionId, streamId: streamId, putInCartStatus: .requested)
            putInCartAnalyticsNew(sessionId: sessionId, streamId: streamId, buttonId: buttonId, linkId: linkId)
            Socket.shared.emitWithoutAck(payload: payload, completion: {
                Socket.shared.emitWithAck(event: SendMessageEvent(message: socketMessage)) { _ in }
            })
        } else {
            Socket.shared.emit(event: putInEvent) { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.profileApi.putInCart(
                    dialogId: dialogId,
                    workerId: workerId,
                    buttonId: strongSelf.dialog.button
                ).subscribe(
                    onSuccess: {
                        print($0)
                    },
                    onFailure: {
                        print($0.localizedDescription)
                    }
                )
                .disposed(by: strongSelf.disposeBag)
                
                Socket.shared.emitWithAck(event: SendMessageEvent(message: socketMessage)) { _ in }
            }
        }
    }
    
    private func putInCartAnalyticsNew(sessionId: Int, streamId: Int, buttonId: Int, linkId: Int) {
        if WidgetVersionManager.shared.isNewWidget {
            guard let userId = UserStore.shared.user.value?.id else {
                return
            }
            ButtonNetwork.shared.emitStreamEvent(
                request: StreamStatisticsRequest(
                    type: "PUT_IN_CART_REQUESTED",
                    params: StreamStatisticsParamsRequest(
                        sessionId: sessionId,
                        streamId: streamId,
                        buttonId: buttonId,
                        linkId: linkId,
                        userId: userId
                    )
                )
            )
            .subscribe()
            .disposed(by: disposeBag)
        }
    }
    
    func createEmptyMessage(highlight: MessageHighlight) -> Message? {
        guard let user = UserStore.shared.user.value else {
            return nil
        }
        let date = Date()
        let newMessage = Message()
        newMessage._id = UUID().uuidString
        newMessage.user = user._id
        newMessage.dialog = dialogId
        newMessage.createdAt = date.toString()
        newMessage.updatedAt = date.toString()
        newMessage.type = .Dialog
        newMessage.messageText = "addToBasketRequestSent".localizedFromJSON
        newMessage.highlight = highlight
        return newMessage
    }
    
    func streamStarted() {
        guard let dialogId = dialogId, let workerId = UserStore.shared.user.value?._id else {
            return
        }
        let recordsUrl = dialog.trimdPublishingUrl().isEmpty ? recordStreamUrl : dialog.trimdPublishingUrl()
        
        profileApi.streamStarted(
            dialogId: dialogId,
            workerId: workerId,
            buttonId: dialog.button,
            streamId: currentStreamId,
            streamRecordingUrl: "\(recordsUrl)/client/records/\(streamName).mp4",
            subtitleText: nil
        )
        .subscribe()
        .disposed(by: disposeBag)
    }
    
    func getName(for userId: String) -> String {
        return names[userId] ?? "userOwner".localizedFromJSON
    }
    
    func check(completion: @escaping () -> Void) {
        guard let _dialogId = dialogId, let appointmentDate = dialog.appointmentAsDate() else {
            return
        }
        
        let _buttonId = dialog.button
        profileApi.getMessages(dialogId: _dialogId)
            .asObservable()
            .map { messages -> Bool in
                guard let userId = UserStore.shared.user.value?._id else {
                    return false
                }
                return messages.filter { $0.createdAtAsDate() > appointmentDate && $0.user == userId }.count == 0
            }
            .map { [weak self] isEmpty in
                guard let appointmentString = self?.dialog.appointmentDate,
                      let streamerId = UserStore.shared.user.value?._id,
                      let dialogId = self?.dialogId else {
                    return
                }
                if isEmpty {
                    guard let strongSelf = self else { return }
                    strongSelf.profileApi.appointmentStreamerShowed(
                        dialogId: dialogId,
                        workerId: streamerId,
                        buttonId: _buttonId,
                        appointDate: appointmentString
                    )
                    .subscribe()
                    .disposed(by: strongSelf.disposeBag)
                }
                completion()
            }
            .subscribe()
            .disposed(by: disposeBag)
    }
    
    private var audioSession: FPWCSApi2Session?
    private var audioStream: FPWCSApi2Stream?
    
    func startStreamAudio() {
        let streamUrl = self.dialog.trimdStreamUrl().isEmpty ? streamConnectURL : self.dialog.trimdStreamUrl()
        guard let url = NSURL(string: streamUrl) else { return }
        let urlServer = String(format: "%@://%@", url.scheme!, url.host!)
        let options = FPWCSApi2SessionOptions()
        options.urlServer = urlServer
        options.appKey = "defaultApp"
        audioSession = try? FPWCSApi2.createSession(options)
        audioSession?.on(.fpwcsSessionStatusEstablished, callback: { [weak self] _ in
            guard let strongSelf = self,
                  let session = strongSelf.audioSession else {
                return
            }
            do {
                try strongSelf.create(from: session)
            } catch {
                print(error)
            }
        })
        audioSession?.on(.fpwcsSessionStatusDisconnected, callback: { [weak self] _ in
            self?.onDisconnected()
        })
        
        audioSession?.on(.fpwcsSessionStatusFailed, callback: { [weak self] _ in
            self?.onDisconnected()
        })
        audioSession?.connect()
    }
    
    func stopStreamAudio() {
        onDisconnected()
        StreamInjectService.shared.terminateMixer()
    }
    
    private func onDisconnected() {
        audioSession?.disconnect()
        try? audioStream?.stop()
        audioSession = nil
        audioStream = nil
    }
    
    private func create(from session: FPWCSApi2Session) throws {
        let options = FPWCSApi2StreamOptions()
        options.transport = .fpwcsTransportTCP
        options.name = session.getID()
        options.record = true
        options.constraints = FPWCSApi2MediaConstraints(audio: true, video: false)
        try audioStream = session.createStream(options)
        
        audioStream?.on(.fpwcsStreamStatusPublishing, callback: { _ in
            StreamInjectService.shared.addStreamToMixer(streamName: options.name) { error in
                let defaults = UserDefaults(suiteName: "group.eyezon") ?? .standard
                guard error == nil, let streamContainerName = defaults.string(forKey: "streamContainerName"),
                      let mixerStreamName = defaults.string(forKey: "mixerStreamName") else {
                    return
                }
                
                StreamInjectService.shared.setStreamContainerName(streamContainerName)
                StreamInjectService.shared.injectStream(injectingStreamName: mixerStreamName) { error in
                    guard error == nil else {
                        return
                    }
                    print("!STREAM MIXED STREAM INJECT SUCCESS")
                }
            }
        })
        
        audioStream?.on(.fpwcsStreamStatusUnpublished, callback: { [weak self] _ in
            self?.audioSession?.disconnect()
        })
        
        audioStream?.on(.fpwcsStreamStatusFailed, callback: { [weak self] _ in
            self?.audioSession?.disconnect()
        })
        
        try audioStream?.publish()
    }
    
    func requestClientVideo() {
        if WidgetVersionManager.shared.isNewWidget {
            guard let sessionId = dialog.id, let streamId = currentStreamId else {
                return
            }
            let payload = TwoWayStreamPayload(enabled: true, streamId: streamId, sessionId: sessionId, userId: UserStore.shared.user.value?.id ?? 0)
            Socket.shared.emitNew(payload: payload, completion: { [weak self] in
                self?.sendAnalyticEvent(type: .STREAMER_ASKED_TWO_WAY_STREAM, sessionId)
            })
        } else {
            let event = VideoRequest(dialogId: dialogId, status: .PENDING)
            Socket.shared.emit(event: event)
        }
    }
    
    func stopClientVideo(completion: @escaping EmptyAction) {
        if WidgetVersionManager.shared.isNewWidget {
            guard let sessionId = dialog.id, let streamId = currentStreamId else {
                return
            }
            let payload = TwoWayStreamPayload(enabled: false, streamId: streamId, sessionId: sessionId, userId: UserStore.shared.user.value?.id ?? 0)
            Socket.shared.emitNew(payload: payload, completion: { [weak self] in
                self?.clientParticipant?.stop()
                completion()
            })
        } else {
            let event = VideoRequest(dialogId: dialogId, status: .OFF)
            Socket.shared.emit(event: event) { [weak self] in
                self?.clientParticipant?.stop()
                completion()
            }
        }
    }
    
    func setDetectedBarcode(_ value: String) {
        detectedBarcode = value
    }
    
    func startSubtitlesStream(with languageCode: String) {
        guard let dialogId = dialogId else {
            return
        }
        subtitles = true
        if WidgetVersionManager.shared.isNewWidget {
            startSubtitlesOnNewWidget(with: languageCode)
        } else {
            let event = SetSubtitlesStatus(dialogId: dialogId, status: "ACCEPTED", streamName: self.streamName)
            Socket.shared.emit(event: event) {
                DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(100)) {
                    Socket.shared.emit(event: StreamFinishedEvent(dialogId: dialogId)) { [weak self] in
                        guard let strongSelf = self else {
                            return
                        }
                        try? strongSelf.publishStream.stop()
                        strongSelf.clearRoom()
                        DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(100)) { [weak self] in
                            guard let strongSelf = self else {
                                return
                            }
                            strongSelf.connect(isSubs: true, withoutDelay: true) { }
                            strongSelf.recognizeService.prepareAndStartRecording(for: languageCode)
                            strongSelf.recognizeService.transcriptionObservable
                                .subscribe(onNext: { [weak self] transcription in
                                    guard let dialogId = self?.dialogId, let transcription = transcription else {
                                        return
                                    }
                                    let sendSubs = SendSubtitles(text: transcription, dialogId: dialogId)
                                    print("Recognized \(transcription)")
                                    Socket.shared.emit(event: sendSubs, completion: nil)
                                })
                                .disposed(by: strongSelf.disposeBag)
                        }
                    }
                }
            }
        }
    }
    
    func cancelSubtitles() {
        if WidgetVersionManager.shared.isNewWidget {
            guard let sessionId = dialog.id, let streamId = currentStreamId else {
                return
            }
            let payload = SubtitlesStreamPayload(
                enabled: false,
                streamId: streamId,
                sessionId: sessionId,
                userId: UserStore.shared.user.value?.id ?? 0
            )
            Socket.shared.emitNew(payload: payload, completion: { [weak self] in
                self?.sendAnalyticEvent(type: .STREAMER_DECLINED_SUBTITLES, sessionId)
            })
        } else {
            let event = SetSubtitlesStatus(dialogId: dialogId, status: "DECLINED", streamName: streamName)
            Socket.shared.emit(event: event)
        }
    }
    
    func stopSubtitles() {
        subtitles = false
        recognizeService.stopRecording(final: true)
    }
    
    func sendStopSubsIfNeeded() {
        if WidgetVersionManager.shared.isNewWidget && isSubtitlesOn {
            guard let sessionId = dialog.id, let streamId = currentStreamId else {
                return
            }
            let payload = SubtitlesStreamPayload(
                enabled: false,
                streamId: streamId,
                sessionId: sessionId,
                userId: UserStore.shared.user.value?.id ?? 0
            )
            Socket.shared.emitNew(payload: payload, completion: { })
        }
    }
    
    func sendAnalyticEvent(type: ButtonAnalyticEvents, _ sessionID: Int?) {
        let params: StatisticEventParams = {
            return StatisticEventParams(
                sessionId: sessionID ?? self.dialog.id,
                userState: UserStore.shared.user.value?.state.rawValue,
                userId: UserStore.shared.user.value?.id,
                streamId: self.currentStreamId
            )
        }()
        ButtonNetwork.shared.emitButtonEvent(
            request: StatisticEventRequest(
                type: type.rawValue,
                params: params
            )
        )
        .subscribe()
        .disposed(by: disposeBag)
    }
    
    private func startSubtitlesOnNewWidget(with languageCode: String) {
        guard let sessionId = dialog.id, let streamId = currentStreamId else {
            return
        }
        
        let payload = SubtitlesStreamPayload(
            enabled: true,
            streamId: streamId,
            sessionId: sessionId,
            userId: UserStore.shared.user.value?.id ?? 0
        )
        Socket.shared.emitNew(payload: payload) { [weak self] in
            self?.sendAnalyticEvent(type: .STREAMER_ACCEPTED_SUBTITLES, sessionId)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                Socket.shared.emitWithResponse(
                    Message.self,
                    payload: StreamFinishPayload(
                        streamId: streamId,
                        sessionId: sessionId
                    ),
                    ackAction: { [weak self] _ in
                        guard let strongSelf = self else {
                            return
                        }
                        try? strongSelf.publishStream?.stop()
                        strongSelf.clearRoom()
                        strongSelf.connect(
                            isSubs: true,
                            withoutDelay: true,
                            errorAction: { [weak self] in
                                self?.sendAnalyticEvent(type: .SUBTITLES_ERROR, sessionId)
                            },
                            completion: { }
                        )
                        DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(100)) { [weak self] in
                            guard let strongSelf = self else {
                                return
                            }
                            strongSelf.recognizeService.prepareAndStartRecording(for: languageCode)
                            var isStarted = false
                            strongSelf.isSubtitlesOn = true
                            strongSelf.recognizeService.transcriptionObservable
                                .subscribe(onNext: { [weak self] transcription in
                                    guard let transcription = transcription else {
                                        return
                                    }
                                    let payload = SubtitlesTextPayload(streamId: streamId, sessionId: sessionId, text: transcription)
                                    print("Recognized \(transcription)")
                                    Socket.shared.emitNew(payload: payload, completion: { [weak self] in
                                        guard let strongSelf = self,
                                              let workerId = UserStore.shared.user.value?._id else {
                                            return
                                        }
                                        if !isStarted {
                                            let recordsUrl = strongSelf.dialog.trimdPublishingUrl().isEmpty ? recordStreamUrl : strongSelf.dialog.trimdPublishingUrl()
                                            strongSelf.profileApi.streamStarted(
                                                dialogId: "\(sessionId)",
                                                workerId: workerId,
                                                buttonId: strongSelf.dialog.button,
                                                streamId: streamId,
                                                streamRecordingUrl: "\(recordsUrl)/client/records/\(strongSelf.streamName).mp4",
                                                subtitleText: transcription
                                            ).subscribe().disposed(by: strongSelf.disposeBag)
                                            isStarted = true
                                        }
                                    })
                                })
                                .disposed(by: strongSelf.disposeBag)
                        }
                    }
                )
            }
        }
    }
    
    private func getLastStreamId() {
        guard let sessionId = dialog.id else {
            return
        }
        SessionsNetwork.shared.getRecordedStreams(sessionId: sessionId)
            .asObservable()
            .do { [weak self] streams in
                self?.currentStreamId = streams.last?.id
            }
            .subscribe()
            .disposed(by: disposeBag)
    }
    
    func requestPersonalData() {
        guard let dialogId,
              let sessionId = Int(dialogId) else {
            return
        }
        let payload = PersonalDataRequestPayload(sessionId: sessionId)
        Socket.shared.emitNew(payload: payload, completion: { })
    }
}

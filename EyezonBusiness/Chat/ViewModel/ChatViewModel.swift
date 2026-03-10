//
//  ChatViewModel.swift
//  EyezonBusiness
//
//  Created by Danik's MacBook on 03/10/2019.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation
import RxCocoa
import RxSwift
import RxDataSources
import Photos
import MobileCoreServices

typealias ContentLoadingCompletionHandler = () -> Void
//swiftlint:disable type_body_length
class ChatViewModel {
    enum UIEvent {
        case initial
        case guestJoined(Dialog?)
        case loaded
    }
    
    public var messages: Observable<[AnimatableSectionModel<String, MessageCellModel>]>
    public var errors: Observable<HTTPSService.API>
    public var clientLeaveHandler: (() -> Void)?
    
    private var _messages = BehaviorRelay<[AnimatableSectionModel<String, MessageCellModel>]>.init(value: [])
    private var _errors = BehaviorRelay<HTTPSService.API?>.init(value: nil)
    private var profileApi: ProfileApiProtocol = ProfileApi.shared
    private let disposeBag = DisposeBag()
    private var workerId: String
    private var lastAudioMessagePath: URL!
    private var audioRecorder: AVAudioRecorder!
    private var rawMessages: [Message] = [] {
        didSet {
            if !rawMessages.isEmpty {
                needShowButtons.accept(rawMessages.count > 1)
            }
        }
    }
    private var names: [String: String] = [:]
    private var uiEvents = BehaviorRelay<UIEvent>(value: .initial)
    private var timer: Timer?
    private var totalTime: Double = 0.0
    private var totalTimeInMs: Int = 0
    
    var isNeedReload: BehaviorRelay<Bool> = BehaviorRelay<Bool>.init(value: false)
    var deletedMessagesId = [String]()
    var isPutInCartEnabled: BehaviorRelay<Bool> = BehaviorRelay<Bool>.init(value: true)
    var putInCartStatus: BehaviorRelay<String> = BehaviorRelay<String>.init(value: "READY")
    private var dialogId: String? {
        dialog?._id
    }
    var dialog: Dialog?
    var usersInGroup: [UserInGroup] = []
    var dialogInvitation = false
    var uiEventsObservable: Observable<UIEvent> {
        uiEvents.asObservable().share(replay: 1)
    }
    var needShowButtons: BehaviorRelay<Bool?> = .init(value: nil)
    var personalDataRequestAvailable = false
    
    // swiftlint:disable cyclomatic_complexity
    // swiftlint:disable function_body_length
    init(dialog: Dialog?, workerId: String) {
        self.dialog = dialog
        self.workerId = workerId
        messages = _messages.asObservable().share(replay: 1)
        
        errors = _errors
            .asObservable()
            .flatMap({ (err) -> Observable<HTTPSService.API> in
                guard let _err = err else {
                    return Observable.empty()
                }
                return Observable.just(_err)
            })
            .share(replay: 1)
        
        Socket.shared.events
            .observe(on: MainScheduler.asyncInstance)
            .do(onNext: { [weak self] event in
                guard let strongSelf = self else { return }
                switch event {
                case is ClientUpdated:
                    guard let event = event as? ClientUpdated, "\(event.sessionId)" == strongSelf.dialogId else {
                        return
                    }
                    if let index = strongSelf.dialog?.sessionParticipants?.firstIndex(where: { $0.userId == event.id }) {
                        strongSelf.dialog?.sessionParticipants?[index].userFirstName = event.firstName
                        strongSelf.dialog?.sessionParticipants?[index].userLastName = event.lastName
                    }
                case is NewChatMessageEvent:
                    var messagesValue = strongSelf._messages.value
                    guard let newMessage = (event as? NewChatMessageEvent)?.message, newMessage.dialog == strongSelf.dialogId, !messagesValue.isEmpty else {
                        return
                    }
                    if let attachmentType = newMessage.attachmentType, let attachUrl = newMessage.attachmentUrl {
                        let attach = Attachment()
                        attach.type = attachmentType
                        attach.src = URL(string: attachUrl)!
                        newMessage.attachment = attach
                    }
                    if newMessage.highlight == .guestJoined,
                       !(strongSelf.dialog?.guests.contains(newMessage.user) ?? false) {
                        strongSelf.dialog?.guests.append(newMessage.user)
                        strongSelf.uiEvents.accept(.guestJoined(strongSelf.dialog))
                        strongSelf.usersInGroup.append(
                            UserInGroup(
                                name: newMessage.messageText,
                                isOwner: false
                            )
                        )
                        strongSelf.names[newMessage.user] = newMessage.messageText
                        strongSelf.dialogInvitation = false
                    } else if newMessage.highlight == .dialogInvitation {
                        strongSelf.dialogInvitation = true
                        strongSelf.loadData()
                    }
                    if newMessage.highlight == .personalDataAccepted || newMessage.highlight == .personalDataAcceptedWithoutInfo {
                        strongSelf.personalDataRequestAvailable = false
                    }
                    messagesValue[0].items.append(newMessage.toMessageCellModel())
                    strongSelf._messages.accept(messagesValue)
                    let hasSuccessCart = messagesValue[0].items.contains(where: { $0.message.highlight == .success })
                    if hasSuccessCart {
                        strongSelf.isPutInCartEnabled.accept(false)
                    } else {
                        let hasFail = messagesValue[0].items.contains(where: { $0.message.highlight == .fail })
                        if hasFail {
                            strongSelf.isPutInCartEnabled.accept(true)
                        }
                    }
                    strongSelf.isNeedReload.accept(true)
                case is PutInCartUpdatedEvent:
                    guard let event = event as? PutInCartUpdatedEvent else {
                        return
                    }
                    if WidgetVersionManager.shared.isNewWidget {
                        if event.putInCart == PutInCart.accepted.rawValue {
                            strongSelf.loadData()
                        } else if event.putInCart == PutInCart.declined.rawValue {
                        } else if event.putInCart == PutInCart.requested.rawValue {
                        } else if event.putInCart.isEmpty {
                            strongSelf.loadData()
                        }
                        strongSelf.putInCartStatus.accept(event.putInCart)
                        return
                    }
                case is MessageWasRead:
                    let messagesValue = strongSelf._messages.value
                    if messagesValue.isEmpty == false {
                        messagesValue[0].items.forEach { $0.message.isRead = true }
                        strongSelf._messages.accept(messagesValue)
                        strongSelf.isNeedReload.accept(true)
                    }
                case is DeletedDialogEvent:
                    guard let event = event as? DeletedDialogEvent, strongSelf._messages.value.first?.items.first?.message.dialog == event.dialogId else {
                        return
                    }
                    if let handler = strongSelf.clientLeaveHandler {
                        handler()
                    }
                case is DeletedMessageEvent:
                    guard let event = event as? DeletedMessageEvent, strongSelf.dialogId == event.dialogId else {
                        return
                    }
                    var messagesValue = strongSelf._messages.value
                    if messagesValue.isEmpty == false {
                        guard let messageCellModel = messagesValue[0].items.first(where: { $0.message._id == event.messageId }),
                              let index = messagesValue[0].items.firstIndex(of: messageCellModel) else {
                            return
                        }
                        messageCellModel.message.isDeleted = true
                        messagesValue[0].items[index] = messageCellModel
                        strongSelf._messages.accept(messagesValue)
                        strongSelf.isNeedReload.accept(true)
                    }
                case is AppointmentUpdate:
                    guard let event = event as? AppointmentUpdate, event.appointment.dialogId == strongSelf.dialogId else {
                        return
                    }
                    strongSelf.dialog?.appointmentStatus = event.appointment.appointmentStatus
                default:
                    return
                }
            })
            .subscribe()
            .disposed(by: disposeBag)
        
        loadData()
        guard let _dialogId = self.dialogId else {
            return
        }
        emit(socketEvent: EnterDialogEvent(dialogId: _dialogId))
    }
    
    func socketEvents() -> Observable<IncomingEvent> {
        Socket.shared.events
    }
    
    func emit(socketEvent outcomingEvent: OutcomingEvent) {
        Socket.shared.emit(event: outcomingEvent)
    }
    
    func recordVoice() {
        let audioSession: AVAudioSession = AVAudioSession.sharedInstance()
        
        do {
            try audioSession.setCategory(AVAudioSession.Category(rawValue: convertFromAVAudioSessionCategory(AVAudioSession.Category.playAndRecord)), mode: .default)
            try audioSession.setActive(true)
        } catch let err {
            print(err)
            return
        }
        
        let docDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        lastAudioMessagePath = docDir.appendingPathComponent("record\(Date().hashValue).caf")
        
        let recordSettings = [AVFormatIDKey: kAudioFormatAppleIMA4,
                            AVSampleRateKey: 44100.0,
                      AVNumberOfChannelsKey: 2,
                        AVEncoderBitRateKey: 12800,
                     AVLinearPCMBitDepthKey: 16,
                   AVEncoderAudioQualityKey: AVAudioQuality.max.rawValue] as [String: Any]
        
        do {
            try audioRecorder = AVAudioRecorder(url: lastAudioMessagePath, settings: recordSettings)
        } catch let err {
            print(err)
        }
        audioRecorder.record()
    }
    
    func stopRecordAndSendMessage(completion: @escaping ContentLoadingCompletionHandler) {
        let isLessOneSecond = audioRecorder.currentTime < 1
        audioRecorder.stop()
        
        guard let _dialogId = dialogId else {
            return
        }
        if !isLessOneSecond {
            FileUploader.shared.uploadAudio(lastAudioMessagePath, dialogId: _dialogId)
                .observe(on: MainScheduler.asyncInstance)
                .do(onSuccess: { [weak self] in
                    guard let strongSelf = self else { return }
                    strongSelf.sendTextMessage(messageText: "", attachment: strongSelf.createAttachment(type: .Audio, src: $0, thumbnail: URL.init(fileURLWithPath: "")), completion: {
                        completion()
                    })
                })
                .do(onError: { error in
                    print(error)
                })
                .subscribe()
                .disposed(by: disposeBag)
        } else {
            completion()
        }
    }
    
    func dismissRecord() {
        audioRecorder.stop()
        audioRecorder.deleteRecording()
    }
    
    // swiftlint:disable function_body_length
    func sendTextMessage(messageText: String, attachment: Attachment? = nil, completion: ContentLoadingCompletionHandler?) {
        guard let user = UserStore.shared.user.value else {
            return
        }
        guard let messageDialogId = dialogId else {
            return
        }
        
        let socketMessage = SocketMessage()
        socketMessage.userId = user._id
        socketMessage.dialogId = messageDialogId
        socketMessage.messageText = messageText.trim()
        if let messageAttachment = attachment {
            socketMessage.attachmentType = messageAttachment.type.rawValue
            socketMessage.attachmentUrl = "\(messageAttachment.src)"
            socketMessage.attachmentThumb = "\(messageAttachment.thumbnail ?? URL.init(fileURLWithPath: ""))"
        }
        
        let date = Date()
        let newMessage = Message()
        newMessage._id = UUID().uuidString
        newMessage.attachment = attachment
        newMessage.user = user._id
        newMessage.dialog = dialogId
        newMessage.createdAt = date.toString()
        newMessage.updatedAt = date.toString()
        newMessage.type = .Dialog
        newMessage.messageText = messageText
        
        if Socket.shared.currentStatus == .disconnected || Socket.shared.currentStatus == .notConnected {
            AlertViewController.showAlert(
                firstAction: (
                    action: {
                        exit(-1)
                    },
                    title: "restart".localizedFromJSON,
                    comleteAction: true,
                    style: .destructive
                ),
                secondAction: (
                    action: nil,
                    title: "",
                    style: .normal
                ),
                title: "error".localizedFromJSON,
                text: "restartError".localizedFromJSON
            )
        } else {
            if WidgetVersionManager.shared.isNewWidget {
                Socket.shared.emitWithResponse(
                    Message.self,
                    payload: SendMessagePayload(message: socketMessage),
                    ackAction: { [weak self] _ in
                        if let strongSelf = self {
                            guard let sessionId = strongSelf.dialog?.id,
                                  let userState = UserStore.shared.user.value?.state.rawValue,
                                  let userId = UserStore.shared.user.value?.id else {
                                return
                            }
                            ButtonNetwork.shared.emitButtonEvent(
                                request: StatisticEventRequest(
                                    type: "streamer_sent_message".uppercased(),
                                    params: StatisticEventParams(
                                        sessionId: sessionId,
                                        userState: userState,
                                        userId: userId
                                    )
                                )
                            ).subscribe().disposed(by: strongSelf.disposeBag)
                            
                        }
                        if let completion = completion {
                            completion()
                        }
                    }
                )
            } else {
                if let status = dialog?.appointmentStatus, status == .expired {
                    check {
                        Socket.shared.emitWithAck(event: SendMessageEvent(message: socketMessage)) { [weak self] (messageId) in
                            guard let strongSelf = self else { return }
                            if strongSelf._messages.value.isEmpty { return }
                            var messagesSection = strongSelf._messages.value[0]
                            newMessage._id = messageId
                            messagesSection.items.append(newMessage.toMessageCellModel())
                            strongSelf._messages.accept([messagesSection])
                            if let completion = completion {
                                completion()
                            }
                        }
                    }
                } else {
                    Socket.shared.emitWithAck(event: SendMessageEvent(message: socketMessage)) { [weak self] (messageId) in
                        guard let strongSelf = self else { return }
                        if strongSelf._messages.value.isEmpty { return }
                        var messagesSection = strongSelf._messages.value[0]
                        newMessage._id = messageId
                        messagesSection.items.append(newMessage.toMessageCellModel())
                        strongSelf._messages.accept([messagesSection])
                        if let completion = completion {
                            completion()
                        }
                    }
                }
            }
        }
    }
    
    func sendPhotoMessage(photo: UIImage, completion: @escaping ContentLoadingCompletionHandler) {
        guard let _dialogId = dialogId else {
            return
        }
        FileUploader.shared.uploadPhoto(photo.resizeImage(targetSize: CGSize(width: 1280, height: 960)), dialogId: _dialogId)
            .observe(on: MainScheduler.asyncInstance)
            .do(onSuccess: { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.sendTextMessage(messageText: "", attachment: strongSelf.createAttachment(type: .Photo, src: $0, thumbnail: URL.init(fileURLWithPath: "")), completion: {
                    completion()
                })
            })
            .do(onError: { error in
                print(error)
            })
            .subscribe()
            .disposed(by: disposeBag)
    }
    
    func sendVideoMessage(videoUrl: URL, completion: @escaping ContentLoadingCompletionHandler) {
        guard let _dialogId = dialogId else {
            return
        }
        FileUploader.shared.uploadVideo(videoUrl, dialogId: _dialogId)
            .observe(on: MainScheduler.asyncInstance)
            .do(onSuccess: { [weak self] videoPair in
                guard let strongSelf = self else { return }
                strongSelf.sendTextMessage(messageText: "", attachment: strongSelf.createAttachment(type: .Video, src: videoPair.videoURL, thumbnail: videoPair.thumbnailURL), completion: {
                    completion()
                })
            })
            .do(onError: { error in
                print(error)
            })
            .subscribe()
            .disposed(by: disposeBag)
    }
    
    private func createAttachment(type: AttachmentType, src: URL, thumbnail: URL) -> Attachment {
        let attachment = Attachment()
        attachment.type = type
        attachment.src = src
        attachment.thumbnail = thumbnail
        return attachment
    }
    
    public func loadData() {
        guard let _dialogId = dialogId else {
            return
        }
        var dataSignal = profileApi.getMessages(dialogId: _dialogId)
        if WidgetVersionManager.shared.isNewWidget {
            NotificationToastController.shared.setCurrentSessionId(Int(_dialogId)!)
            dataSignal = Single.zip(dataSignal, SessionsNetwork.shared.getRecordedStreams(sessionId: Int(_dialogId)!))
                .flatMap { messages, streams in
                    var changedMessages = [Message]()
                    for message in messages {
                        if let id = message.id, message.attachmentType == .Stream,
                           let stream = streams.first(where: { $0.id == id }) {
                            let attach = Attachment()
                            attach.type = .Video
                            attach.src = URL(string: stream.recordingPartsUrls[0].recordingUrl)!
                            message.attachment = attach
                        } else if let attachmentType = message.attachmentType, let attachUrl = message.attachmentUrl {
                            let attach = Attachment()
                            attach.type = attachmentType
                            attach.message = message._id
                            attach.src = URL(string: attachUrl)!
                            message.attachment = attach
                        }
                        changedMessages.append(message)
                    }
                    return .just(changedMessages)
                }
        }
        dataSignal.asObservable()
            .do(onError: { [weak self] error in
                guard let strongSelf = self else { return }
                strongSelf._errors.accept(error as? HTTPSService.API)
            })
            .do(onNext: { [weak self] messages in
                guard let strongSelf = self else { return }
                let hasSuccessCart = messages.contains(where: { $0.highlight == .success })
                strongSelf.isPutInCartEnabled.accept(!hasSuccessCart)
                NotificationToastController.shared.setCurrentDialogId(_dialogId)
                DispatchQueue.main.async {
                    if UIApplication.shared.windows.first(where: { $0.isKeyWindow })?.topViewController() is StreamViewController {
                    } else {
                        strongSelf.emit(socketEvent: ReadAllMessagesEvent(dialogId: _dialogId))
                    }
                }
                strongSelf.rawMessages = messages
                strongSelf.personalDataRequestAvailable = !messages.contains(where: {
                    $0.highlight == .personalDataAccepted || $0.highlight == .personalDataAcceptedWithoutInfo
                })
                var names = [(String, String)]()
                if WidgetVersionManager.shared.isNewWidget {
                    names = strongSelf.dialog?.sessionParticipants?.filter({ $0.type != .STREAMER }).compactMap {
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
                if messages.contains(where: { $0.highlight == .guestJoined }) {
                    strongSelf.usersInGroup = names.map({ UserInGroup(name: $0.1, isOwner: strongSelf.dialog?.client == $0.0 )})
                    strongSelf.names = namesDict
                }
                strongSelf.isNeedReload.accept(true)
            }, afterCompleted: { [weak self] in
                self?.uiEvents.accept(.loaded)
            })
            .catchAndReturn([])
            .map { [weak self] messages -> [AnimatableSectionModel<String, MessageCellModel>] in
                [
                    AnimatableSectionModel(model: "Сообщения", items: messages.filter({ $0.highlight != .dialogInvitation }).map { (message: Message) -> MessageCellModel in
                        message.toMessageCellModel()
                    })
                ] + ((self?.dialog?.isDeleted ?? false) ? [AnimatableSectionModel(model: "", items: [MessageCellModel.DialogEnd(Message())])] : [])
            }
            .bind(to: _messages)
            .disposed(by: disposeBag)
    }
    
    func removeDialog(_ dialogId: String) {
        guard let user = UserStore.shared.user.value else {
            return
        }
        if WidgetVersionManager.shared.isNewWidget, let id = Int(dialogId) {
            let payload = DeleteSession(sessionId: id)
            Socket.shared.emitNew(payload: payload, completion: { })
        } else {
            Socket.shared.emit(event: DeleteDialogEvent(userId: user._id, dialogId: dialogId)) { }
        }
    }
    
    func removeDialogLikeSpam(_ dialogId: String) {
        guard let user = UserStore.shared.user.value else {
            return
        }
        Socket.shared.emit(event: MarkSpamDialogEvent(userId: user._id, dialogId: dialogId)) { }
    }
    
    func removeMessage(_ dialogId: String, messageId: String) {
        Socket.shared.emit(event: DeleteMessageEvent(dialogId: dialogId, messageId: messageId)) { [weak self] in
            guard let strongSelf = self else {
                return
            }
            strongSelf.deletedMessagesId.append(messageId)
        }
    }
    
    func emitPutInCart() {
        guard let dialogId = dialogId,
              let user = UserStore.shared.user.value,
              let buttonID = dialog?.button,
              let workerId = UserStore.shared.user.value?._id
        else {
            return
        }
        let putInEvent = PutInCartEvent(dialogId: dialogId, putInCart: PutInCart.streamer.rawValue, barcode: "")
        let socketMessage = SocketMessage()
        socketMessage.userId = user._id
        socketMessage.dialogId = dialogId
        socketMessage.highlight = MessageHighlight.streamerRequest.rawValue
        let newMessage = createEmptyMessage(highlight: .streamerRequest)!
        socketMessage.messageText = newMessage.messageText
        
        if WidgetVersionManager.shared.isNewWidget {
            guard let sessionId = Int(dialogId),
                  let buttonId = dialog?.buttonId,
                  let linkId = dialog?.linkId else {
                return
            }
            
            let payload = NewPutInCartEvent(sessionId: sessionId, streamId: 0, putInCartStatus: .requested)
            putInCartAnalyticsNew(sessionId: sessionId, buttonId: buttonId, linkId: linkId)
            Socket.shared.emitWithoutAck(payload: payload, completion: {
                Socket.shared.emitWithAck(event: SendMessageEvent(message: socketMessage)) { _ in }
            })
        } else {
            Socket.shared.emit(event: putInEvent) { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.profileApi.putInCart(
                    dialogId: dialogId,
                    workerId: workerId,
                    buttonId: buttonID
                ).subscribe(
                    onSuccess: {
                        print($0)
                    },
                    onFailure: {
                        print($0.localizedDescription)
                    }
                )
                .disposed(by: strongSelf.disposeBag)
                Socket.shared.emitWithAck(event: SendMessageEvent(message: socketMessage)) { (messageId) in
                    if strongSelf._messages.value.isEmpty { return }
                    var messagesSection = strongSelf._messages.value[0]
                    newMessage._id = messageId
                    messagesSection.items.append(newMessage.toMessageCellModel())
                    strongSelf._messages.accept([messagesSection])
                }
            }
        }
    }
    
    private func putInCartAnalyticsNew(sessionId: Int, buttonId: Int, linkId: Int) {
        if WidgetVersionManager.shared.isNewWidget {
            guard let userId = UserStore.shared.user.value?.id else {
                return
            }
            ButtonNetwork.shared.emitStreamEvent(
                request: StreamStatisticsRequest(
                    type: "PUT_IN_CART_REQUESTED",
                    params: StreamStatisticsParamsRequest(
                        sessionId: sessionId,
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
    
    private func check(completion: @escaping () -> Void) {
        guard let _dialogId = dialogId,
              let appointmentDate = dialog?.appointmentAsDate(),
              let _buttonId = dialog?.button
        else {
            return
        }
        profileApi.getMessages(dialogId: _dialogId)
            .asObservable()
            .map { messages -> Bool in
                guard let userId = UserStore.shared.user.value?._id else {
                    return false
                }
                return messages.filter { $0.createdAtAsDate() > appointmentDate && $0.user == userId }.count == 0
            }
            .map { [weak self] isEmpty in
                guard let appointmentString = self?.dialog?.appointmentDate,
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
    
    func getName(for userId: String) -> String {
        return names[userId] ?? ""
    }
    
    func start() {
        totalTime = 0
        totalTimeInMs = 0
        timer = Timer.scheduledTimer(withTimeInterval: 0.001, repeats: true, block: { [weak self] t in
            self?.totalTime += t.timeInterval
        })
    }
    
    func sendTimeStatistic() {
        timer?.invalidate()
        timer = nil
        
        totalTimeInMs = Int(totalTime * 1000)
        
        if WidgetVersionManager.shared.isNewWidget {
            guard let dialogId,
                  let sessionId = Int(dialogId),
                  let userId = UserStore.shared.user.value?.id else {
                return
            }
            let payload = UpdateTimeInSessionPayload(userId: userId, sessionId: sessionId, timeInc: Int(totalTime))
            Socket.shared.emitNew(payload: payload, completion: { })
        } else {
            guard let dialogId = dialogId else { return }
            let timeStatisticEvent = ChatTimeStatistic(dialogId: dialogId, timeMs: totalTimeInMs)
            Socket.shared.emit(event: timeStatisticEvent)
        }
    }
    
    func requestPersonalData() {
        guard let dialogId,
              let sessionId = Int(dialogId) else {
            return
        }
        let payload = PersonalDataRequestPayload(sessionId: sessionId)
        Socket.shared.emitNew(payload: payload, completion: { })
    }
    
    func readMessages() {
        guard let dialogId,
              let id = Int(dialogId),
              let userId = UserStore.shared.user.value?.id else {
            return
        }
        let payload = ReadMessagesPayload(sessionId: id, userId: userId)
        Socket.shared.emitNew(payload: payload, completion: { })
    }
    
    /// Метод загрузки видео и его открытия в дальнейшем (в рамках поиска бага с гличем видео)
    /// private - чтобы случайно не использовать, при необходимости выпилить метод и сам VideoDownloader
    private var isLoadingProgress = false
    private func loadVideo(url: URL?, completion: @escaping (URL?) -> Void) {
        guard !isLoadingProgress else {
            completion(nil)
            return
        }
        isLoadingProgress.toggle()
        VideoDownloader.shared.loadVideo(url: url) { [weak self] savedUrl, _ in
            defer { self?.isLoadingProgress.toggle() }
            guard let savedUrl = savedUrl else {
                completion(nil)
                return
            }
            DispatchQueue.main.async {
                completion(savedUrl)
            }
        }
    }
}

extension Message {
    func toMessageCellModel() -> MessageCellModel {
        if let attachmentType = self.attachment?.type {
            switch attachmentType {
            case .Photo:
                return MessageCellModel.ImageMessage(self)
            case .Video:
                return MessageCellModel.VideoMessage(self)
            case .Audio:
                return MessageCellModel.VoiceMessage(self)
            default:
                return MessageCellModel.TextMessage(self)
            }
        } else {
            return MessageCellModel.TextMessage(self)
        }
    }
}

private func convertFromAVAudioSessionCategory(_ input: AVAudioSession.Category) -> String {
    return input.rawValue
}

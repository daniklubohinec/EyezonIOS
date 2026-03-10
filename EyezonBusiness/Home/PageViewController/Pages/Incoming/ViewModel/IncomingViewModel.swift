//
//  IncomingViewModel.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 17.05.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation
import RxCocoa
import RxSwift
import RxDataSources

// swiftlint:disable type_body_length
class IncomingViewModel: HomeViewModelProtocol {
    
    let disposeBag = DisposeBag()
    
    var limit = 20
    var offset = 0
    var isNeedReload: BehaviorRelay<Bool> = BehaviorRelay<Bool>.init(value: false)
    var data: BehaviorRelay<[AnimatableSectionModel<String, CellModel>]> = BehaviorRelay<[AnimatableSectionModel<String, CellModel>]>.init(value: [])
    var totalCountObserve = BehaviorRelay<Int>.init(value: -1)
    public let inProgress = BehaviorRelay<Bool>.init(value: false)
    
    private var profileApi = ProfileApi.shared
    private var _errors = BehaviorRelay<HTTPSService.API?>.init(value: nil)
    
    public var dialogs: Observable<[AnimatableSectionModel<String, CellModel>]>
    public var errors: Observable<HTTPSService.API>
    var isNeedOpenNewDialog = BehaviorRelay<(isSucceed: Bool, acceptedDialog: Dialog)?>.init(value: nil)
    var allDialogsLoaded = false
    private var checkExpiredTimers: Timer?
    /// Eyezon 2.0
    private var currentPage: Int = 1
    private var totalPageCount: Int = 0
    
    // swiftlint:disable cyclomatic_complexity
    // swiftlint:disable function_body_length
    init() {
        dialogs = data.asObservable().share(replay: 1)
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
                case is SessionParticipantStateUpdated:
                    guard let payload = event as? SessionParticipantStateUpdated else { return }
                    let value = strongSelf.data.value
                    let needUpdate = value.contains { model in
                        return model.items.contains(where: { $0.dialog.id == payload.sessionId })
                    }
                    if needUpdate {
                        if !value.isEmpty,
                           let index = value[0].items.lastIndex(where: { $0.dialog.id == payload.sessionId }) {
                            var participants = value[0].items[index].dialog.sessionParticipants
                            if let participantIndex = participants?.firstIndex(where: { $0.userId == payload.userId }) {
                                participants?[participantIndex].state = payload.state
                            }
                            value[0].items[index].dialog.sessionParticipants = participants
                        }
                        strongSelf.data.accept(value)
                        strongSelf.isNeedReload.accept(true)
                    }
                case is NewRequestEvent, is DeletedDialogEvent, is DialogAcceptedEvent, is DialogAcceptedByOtherEvent:
                    if let newRequest = event as? NewRequestEvent {
                        var value = strongSelf.data.value
                        strongSelf.totalCountObserve.accept(strongSelf.totalCountObserve.value + 1)
                        if !value.isEmpty {
                            if !value[0].items.contains(where: { $0.dialog._id == newRequest.request._id }) {
                                value[0].items.insert(CellModel.Active(newRequest.request), at: 0)
                                if WidgetVersionManager.shared.isNewWidget {
                                    value[0].items = IncomingViewModel.sortCellModels(value[0].items)
                                } else {
                                    value[0].items = value[0].items.sorted { ($0.dialog.createdAtAsDate() > $1.dialog.createdAtAsDate()) || (($0.dialog.requestReturned ?? false) && !($1.dialog.requestReturned ?? false)) }
                                }
                                strongSelf.data.accept(value)
                                strongSelf.isNeedReload.accept(true)
                            } else {
                                if let index = value[0].items.firstIndex(where: { $0.dialog._id == newRequest.request._id }) {
                                    value[0].items[index] = CellModel.Active(newRequest.request)
                                    if WidgetVersionManager.shared.isNewWidget {
                                        value[0].items = IncomingViewModel.sortCellModels(value[0].items)
                                    }
                                    strongSelf.data.accept(value)
                                    strongSelf.isNeedReload.accept(true)
                                }
                            }
                        } else {
                            let sectionModel = AnimatableSectionModel<String, CellModel>.init(model: "", items: [CellModel.Active(newRequest.request)])
                            value.append(sectionModel)
                            strongSelf.data.accept(value)
                            strongSelf.isNeedReload.accept(true)
                        }
                        let totalCount = strongSelf.data.value.first?.items.count ?? 0
                        strongSelf.totalCountObserve.accept(totalCount)
                    } else if let deleteEvent = event as? DeletedDialogEvent {
                        var value = strongSelf.data.value
                        strongSelf.totalCountObserve.accept(strongSelf.totalCountObserve.value - 1)
                        if !value.isEmpty {
                            value[0].items.removeAll(where: { $0.dialog._id == deleteEvent.dialogId })
                            strongSelf.data.accept(value)
                            strongSelf.isNeedReload.accept(true)
                            let totalCount = strongSelf.data.value.first?.items.count ?? 0
                            strongSelf.totalCountObserve.accept(totalCount)
                        }
                    } else if let acceptEvent = event as? DialogAcceptedEvent {
                        var value = strongSelf.data.value
                        if !value.isEmpty {
                            if value[0].items.contains(where: { $0.dialog._id == acceptEvent.dialogId }) {
                                guard let cellModel = value[0].items.first(where: { $0.dialog._id == acceptEvent.dialogId }) else {
                                    return
                                }
                                if WidgetVersionManager.shared.isNewWidget,
                                   acceptEvent.userId == UserStore.shared.user.value?._id {
                                    strongSelf.isNeedOpenNewDialog.accept((acceptEvent.isSucceed, cellModel.dialog))
                                } else if !WidgetVersionManager.shared.isNewWidget {
                                    strongSelf.isNeedOpenNewDialog.accept((acceptEvent.isSucceed, cellModel.dialog))
                                }
                            }
                            value[0].items.removeAll(where: { $0.dialog._id == acceptEvent.dialogId })
                            strongSelf.data.accept(value)
                            strongSelf.isNeedReload.accept(true)
                        }
                    } else if let acceptEvent = event as? DialogAcceptedByOtherEvent {
                        var value = strongSelf.data.value
                        if !value.isEmpty {
                            value[0].items.removeAll(where: { $0.dialog._id == acceptEvent.dialogId })
                            strongSelf.data.accept(value)
                            strongSelf.isNeedReload.accept(true)
                            let totalCount = strongSelf.data.value.first?.items.count ?? 0
                            strongSelf.totalCountObserve.accept(totalCount)
                        }
                    }
                case is ClientEnteredDialog:
                    guard let event = event as? ClientEnteredDialog else {
                        return
                    }
                    if WidgetVersionManager.shared.isNewWidget, let userId = event.userId {
                        let value = strongSelf.data.value
                        if !value.isEmpty,
                           let index = value[0].items.lastIndex(where: { $0.dialog._id == event.dialogId }) {
                            var vkNotification = value[0].items[index].dialog.vkNotifications
                            var emailNotification = value[0].items[index].dialog.emailNotifications
                            var participants = value[0].items[index].dialog.sessionParticipants
                            if let index = participants?.firstIndex(where: { $0.userId == userId }) {
                                participants?[index].online = true
                            }
                            
                            if WidgetVersionManager.shared.isNewWidget {
                                ButtonNetwork.shared.emitButtonEvent(
                                    request: StatisticEventRequest(
                                        type: "SESSION_ACCEPTED",
                                        params: StatisticEventParams(
                                            sessionId: value[0].items[index].dialog.id,
                                            userState: UserStore.shared.user.value?.state.rawValue,
                                            userId: UserStore.shared.user.value?.id,
                                            clientVkNotifications: vkNotification,
                                            clientEmailNotifications: emailNotification,
                                            clientSessionParticipantState: participants?[index].state
                                        )
                                    )
                                ).subscribe().disposed(by: strongSelf.disposeBag)
                            }
                            
                            value[0].items[index].dialog.sessionParticipants = participants
                        }
                        strongSelf.data.accept(value)
                        strongSelf.isNeedReload.accept(true)
                        return
                    }
                    // Change isClientOnline
                    let value = strongSelf.data.value
                    if !value.isEmpty {
                        if let index = value[0].items.lastIndex(where: { $0.dialog._id == event.dialogId }) {
                            value[0].items[index].dialog.isClientOnline = true
                        }
                        strongSelf.data.accept(value)
                        strongSelf.isNeedReload.accept(true)
                    }
                case is ClientLeftDialog:
                    guard let event = event as? ClientLeftDialog else {
                        return
                    }
                    if WidgetVersionManager.shared.isNewWidget, let userId = event.userId {
                        let value = strongSelf.data.value
                        if !value.isEmpty,
                           let index = value[0].items.lastIndex(where: { $0.dialog._id == event.dialogId }) {
                            var participants = value[0].items[index].dialog.sessionParticipants
                            if let index = participants?.firstIndex(where: { $0.userId == userId }) {
                                participants?[index].online = false
                            }
                            value[0].items[index].dialog.sessionParticipants = participants
                        }
                        strongSelf.data.accept(value)
                        strongSelf.isNeedReload.accept(true)
                        return
                    }
                    // Change isClientOnline
                    let value = strongSelf.data.value
                    if !value.isEmpty {
                        if let index = value[0].items.lastIndex(where: { $0.dialog._id == event.dialogId }) {
                            value[0].items[index].dialog.isClientOnline = false
                        }
                        strongSelf.data.accept(value)
                        strongSelf.isNeedReload.accept(true)
                    }
                case is AppointmentUpdate:
                    if let appointment = (event as? AppointmentUpdate)?.appointment, appointment.appointmentStatus == .accepted {
                        let isoDate = appointment.appointmentDate
                        let dateFormatter = DateFormatter()
                        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ"
                        var localeId = dateFormatter.locale.identifier
                        if !localeId.hasSuffix("_POSIX") {
                            localeId = localeId.appending("_POSIX")
                            dateFormatter.locale = Locale(identifier: localeId)
                        }
                        dateFormatter.timeZone = TimeZone.autoupdatingCurrent
                        guard let appointmentDate = dateFormatter.date(from: isoDate) else {
                            return
                        }
                        if !AppointmentStore.shared.currentAppointmentsDates.contains(appointmentDate) {
                            AppointmentStore.shared.currentAppointmentsDates.append(appointmentDate)
                        }
                    }
                default:
                    return
                }
            })
            .subscribe()
            .disposed(by: disposeBag)
        if !WidgetVersionManager.shared.isNewWidget {
            checkExpiredTimers = Timer.scheduledTimer(timeInterval: 5, target: self, selector: #selector(checkExpiredTimer), userInfo: nil, repeats: true)
        }
    }
    // swiftlint:enable cyclomatic_complexity
    func resetLimit() {
        data.accept([])
        offset = 0
        allDialogsLoaded = false
        currentPage = 0
    }
    
    func updateRequestCount() {
        guard let userId = UserStore.shared.user.value?._id else {   return }
        profileApi.getDialogs(userId: userId, type: .Active, limit: limit, offset: offset, page: currentPage)?
            .asObservable()
            .map({ [weak self] (response) -> [Dialog] in
                let oldCount = self?.data.value.first?.items.count ?? 0
                let totalCount = oldCount + response.data.count
                self?.totalCountObserve.accept(totalCount)
                return response.data
            })
            .catchAndReturn([])
            .subscribe()
            .disposed(by: disposeBag)
    }
    
    func loadData(delay: RxTimeInterval, isNeedRaiseLimit: Bool = false, isNeedReload: Bool = false) {
        guard let userId = UserStore.shared.user.value?._id, !allDialogsLoaded else {
            return
        }
        
        NotificationCenter.default.post(name: Notification.Name("checkUserStatus"), object: nil)
        
        inProgress.accept(true)
        if WidgetVersionManager.shared.isNewWidget {
            currentPage = isNeedRaiseLimit ? currentPage + 1 : currentPage
            if totalPageCount != 0, currentPage > totalPageCount {
                currentPage = totalPageCount
            }
        } else {
            offset = isNeedRaiseLimit ? offset + 20 : offset
        }
        profileApi.getDialogs(userId: userId, type: .Active, limit: limit, offset: offset, page: currentPage)?
            .delay(delay, scheduler: MainScheduler.asyncInstance)
            .asObservable()
            .do(onError: { [weak self] error in
                guard let strongSelf = self else { return }
                strongSelf._errors.accept(error as? HTTPSService.API)
            })
            .do(onCompleted: { [weak self] in
                guard let strongSelf = self else { return }
                strongSelf.inProgress.accept(false)
                strongSelf.isNeedReload.accept(isNeedReload)
            })
            .map { response -> SessionsResponseProtocol in
                var response = response
                let filteredDialogs = response.data.reduce(into: [Dialog]()) { partialResult, dialog in
                    if !partialResult.contains(where: { $0._id == dialog._id }) {
                        partialResult.append(dialog)
                    }
                }
                response.data = filteredDialogs
                return response
            }
            .map({ [weak self] (response) -> [Dialog] in
                var data = response.data
                self?.allDialogsLoaded = data.count == 0
                if WidgetVersionManager.shared.isNewWidget {
                    data = response.data.filter({ !$0.archived && $0.status == .Active })
                    self?.allDialogsLoaded = response.page == response.pageCount
                }
                let oldCount = self?.data.value.first?.items.count ?? 0
                let totalCount = oldCount + data.count
                self?.totalCountObserve.accept(totalCount)
                self?.currentPage = response.page
                self?.totalPageCount = response.pageCount
                if WidgetVersionManager.shared.isNewWidget {
                    return IncomingViewModel.sortValues(data)
                }
                return data
            })
            .catchAndReturn([])
            .map { dialogs -> [AnimatableSectionModel<String, CellModel>] in
                if dialogs.count != 0 {
                    return [
                        AnimatableSectionModel(model: "", items: dialogs.filter { (dialog: Dialog) -> Bool in
                            dialog.status == .Active
                        }.map { CellModel.Active($0) })
                    ]
                } else {
                    return [AnimatableSectionModel<String, CellModel>]()
                }
            }
            .subscribe(onNext: { (sectionModel) in
                var value = self.data.value
                if value.first != nil, let items = sectionModel.first?.items {
                    var array = [CellModel]()
                    items.forEach { (cellModel) in
                        if !value[0].items.contains(where: { $0.dialog._id == cellModel.dialog._id }) {
                            array.append(cellModel)
                        }
                    }
                    value[0].items.append(contentsOf: array)
                }
                var sectionModel = sectionModel
                if WidgetVersionManager.shared.isNewWidget {
                    if value.isEmpty, !sectionModel.isEmpty {
                        sectionModel[0].items = IncomingViewModel.sortCellModels(sectionModel[0].items)
                    } else if !value.isEmpty {
                        value[0].items = IncomingViewModel.sortCellModels(value[0].items)
                    }
                }
                self.data.accept(value.isEmpty ? sectionModel : value)
                self.checkExpiredTimer()
            })
            .disposed(by: disposeBag)
    }
    
    func acceptDialog(at indexPath: IndexPath, onError: @escaping () -> Void) {
        if let currentSection = data.value[safe: indexPath.section], indexPath.row <= currentSection.items.count {
            guard let dialogToAccept = currentSection.items[safe: indexPath.row] else {
                return
            }
            
            var dialogId: String
            switch dialogToAccept {
            case .Active(let dialog):
                dialogId = dialog._id
            default: return
            }
            
            guard let user = UserStore.shared.user.value else {
                return
            }
            if WidgetVersionManager.shared.isNewWidget {
                guard let userId = Int(user._id), let sessionId = Int(dialogId) else {
                    return
                }
                Socket.shared.emitNew(
                    payload: SessionAcceptPayload(
                        userId: userId,
                        sessionId: sessionId
                    ),
                    completion: { [weak self] in
                        guard let strongSelf = self else {
                            return
                        }
                        var value = strongSelf.data.value
                        if !value.isEmpty {
                            if value[0].items.contains(where: { $0.dialog._id == dialogId }) {
                                guard let cellModel = value[0].items.first(where: { $0.dialog._id == dialogId }) else {
                                    return
                                }
                                strongSelf.isNeedOpenNewDialog.accept((true, cellModel.dialog))
                            }
                            value[0].items.removeAll(where: { $0.dialog._id == dialogId })
                            strongSelf.data.accept(value)
                            strongSelf.isNeedReload.accept(true)
                        }
                    })
            } else {
                Socket.shared.alreadyAccepted = {
                    DispatchQueue.main.async {
                        onError()
                    }
                }
                Socket.shared.emit(event: AcceptDialogEvent(userId: user._id, dialogId: dialogId)) {  [weak self] in
                    if dialogToAccept.dialog.requestReturned == true, !(dialogToAccept.dialog.requestReturnedText?.isEmpty ?? true) {
                        let socketMessage = SocketMessage()
                        socketMessage.userId = user._id
                        socketMessage.dialogId = dialogId
                        socketMessage.highlight = MessageHighlight.accepted.rawValue
                        Socket.shared.emit(event: SendMessageEvent(message: socketMessage))
                        let previousCount = self?.totalCountObserve.value ?? 0
                        self?.totalCountObserve.accept(previousCount - 1)
                    }
                }
            }
        }
    }
    
    func getDialogIndexPath(dialog: Dialog) -> IndexPath? {
        var indexPath: IndexPath?
        data.value.enumerated().forEach { sectionModel in
            sectionModel.element.items.enumerated().forEach { model in
                if model.element.dialog._id == dialog._id {
                    indexPath = IndexPath(row: model.offset, section: sectionModel.offset)
                }
            }
        }
        return indexPath
    }
    
    @objc
    private func checkExpiredTimer() {
        isNeedReload.accept(true)
    }
    
    static func sortValues(_ values: [Dialog]) -> [Dialog] {
        return values.sorted { (first: Dialog, second: Dialog) in
            let firstParticipant: Participant? = first.sessionParticipants?.first(where: { $0.type != .STREAMER })
            let secondParticipant: Participant? = second.sessionParticipants?.first(where: { $0.type != .STREAMER })

            let firstWidgetState = firstParticipant?.state
            let secondWidgetState = secondParticipant?.state
            
            /// Client is in widget
            if firstWidgetState == .opened, secondWidgetState != .opened {
                return true
            } else if firstWidgetState != .opened, secondWidgetState == .opened {
                return false
            } else if firstWidgetState == .opened, secondWidgetState == .opened {
                return first.updatedAtAsDate() > second.updatedAtAsDate()
            }
            
            /// Widget is minimized
            if firstWidgetState == .minimized, secondWidgetState != .minimized {
                return true
            } else if firstWidgetState != .minimized, secondWidgetState == .minimized {
                return false
            } else if firstWidgetState == .minimized, secondWidgetState == .minimized {
                return first.updatedAtAsDate() > second.updatedAtAsDate()
            }
            
            let firstNotifications = first.vkNotifications || first.emailNotifications
            let secondNotifications = second.vkNotifications || second.emailNotifications
            
            /// Subsribed to notifications
            if firstNotifications, !secondNotifications {
                return true
            } else if !firstNotifications, secondNotifications {
                return false
            } else if firstNotifications, secondNotifications {
                return first.updatedAtAsDate() > second.updatedAtAsDate()
            }
            
            /// Others
            return first.updatedAtAsDate() > second.updatedAtAsDate()
        }
    }
    
    static func sortCellModels(_ values: [CellModel]) -> [CellModel] {
        return values.sorted { model1, model2 in
            let first = model1.dialog
            let second = model2.dialog
            
            let firstParticipant: Participant? = first.sessionParticipants?.first(where: { $0.type != .STREAMER })
            let secondParticipant: Participant? = second.sessionParticipants?.first(where: { $0.type != .STREAMER })

            let firstWidgetState = firstParticipant?.state
            let secondWidgetState = secondParticipant?.state
            
            /// Client is in widget
            if firstWidgetState == .opened, secondWidgetState != .opened {
                return true
            } else if firstWidgetState != .opened, secondWidgetState == .opened {
                return false
            } else if firstWidgetState == .opened, secondWidgetState == .opened {
                return first.updatedAtAsDate() > second.updatedAtAsDate()
            }
            
            /// Widget is minimized
            if firstWidgetState == .minimized, secondWidgetState != .minimized {
                return true
            } else if firstWidgetState != .minimized, secondWidgetState == .minimized {
                return false
            } else if firstWidgetState == .minimized, secondWidgetState == .minimized {
                return first.updatedAtAsDate() > second.updatedAtAsDate()
            }
            
            let firstNotifications = first.vkNotifications || first.emailNotifications
            let secondNotifications = second.vkNotifications || second.emailNotifications
            
            /// Subsribed to notifications
            if firstNotifications, !secondNotifications {
                return true
            } else if !firstNotifications, secondNotifications {
                return false
            } else if firstNotifications, secondNotifications {
                return first.updatedAtAsDate() > second.updatedAtAsDate()
            }
            
            /// Others
            return first.updatedAtAsDate() > second.updatedAtAsDate()
        }
    }
}

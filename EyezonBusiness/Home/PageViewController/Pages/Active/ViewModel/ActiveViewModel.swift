//
//  ActiveViewModel.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 17.05.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation
import RxCocoa
import RxSwift
import RxDataSources

class ActiveViewModel: HomeViewModelProtocol {
    var allDialogsLoaded = false
    let disposeBag = DisposeBag()
    
    var limit = 20
    var offset = 0
    var isNeedReload: BehaviorRelay<Bool> = BehaviorRelay<Bool>.init(value: false)
    var data: BehaviorRelay<[AnimatableSectionModel<String, CellModel>]> = BehaviorRelay<[AnimatableSectionModel<String, CellModel>]>.init(value: [])
    var totalCountObserve = BehaviorRelay<Int>.init(value: -1)
    
    public let inProgress = BehaviorRelay<Bool>.init(value: false)
    
    private var profileApi = ProfileApi.shared
    private var _errors = BehaviorRelay<HTTPSService.API?>.init(value: nil)
    private var stateRelay: BehaviorRelay<ActiveState> = .init(value: .initial)
    private var eventRelay: BehaviorRelay<ActiveEvent?> = .init(value: nil)
    private var selectedDialogs: [Dialog] = []
    
    public var dialogs: Observable<[AnimatableSectionModel<String, CellModel>]>
    public var errors: Observable<HTTPSService.API>
    public var stateObservable: Observable<ActiveState> {
        stateRelay.asObservable().observe(on: MainScheduler.asyncInstance)
    }
    public var eventObservable: Observable<ActiveEvent> {
        eventRelay.compactMap { $0 }.asObservable().observe(on: MainScheduler.asyncInstance)
    }
    /// Eyezon 2.0
    private var currentPage = 1
    private var totalPageCount = 0
    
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
                case is DeletedDialogEvent:
                    if let deleteEvent = event as? DeletedDialogEvent {
                        var value = strongSelf.data.value
                        if !value.isEmpty {
                            value[0].items.removeAll(where: { $0.dialog._id == deleteEvent.dialogId })
                            strongSelf.data.accept(value)
                            strongSelf.isNeedReload.accept(true)
                        }
                    }
                case is NewChatMessageEvent:
                    guard let event = event as? NewChatMessageEvent else {
                        return
                    }
                    if WidgetVersionManager.shared.isNewWidget, let dialogId = event.message.sessionParticipant?.sessionId {
                        let value = strongSelf.data.value
                        if !value.isEmpty,
                           let index = value[0].items.lastIndex(where: { $0.dialog.id == dialogId }) {
                            value[0].items[index].dialog.newMessages += 1
                        }
                        strongSelf.data.accept(value)
                        strongSelf.isNeedReload.accept(true)
                        return
                    }
                case is NewMessageEvent:
                    if let newMessage = event as? NewMessageEvent {
                        var value = strongSelf.data.value
                        if !value.isEmpty {
                            if let index = value[0].items.lastIndex(where: { $0.dialog._id == newMessage.dialog._id }) {
                                value[0].items[index].dialog.unreadCount += 1
                                let tempDialog = value[0].items[index].dialog
                                tempDialog.updatedAt = newMessage.dialog.updatedAt
                                value[0].items.remove(at: index)
                                value[0].items.insert(CellModel.Accepted(tempDialog), at: index)
                            } else {
                                value[0].items.insert(CellModel.Accepted(newMessage.dialog), at: 0)
                            }
                            let sortedValues: [CellModel]
                            if WidgetVersionManager.shared.isNewWidget {
                                sortedValues = ActiveViewModel.sortCellModels(value[0].items)
                            } else {
                                sortedValues = value[0].items.sorted { a, b -> Bool in
                                    let first = a.dialog
                                    let second = b.dialog
                                    let status1 = first.appointmentStatus
                                    let status2 = second.appointmentStatus
                                    if status1 == .accepted, let fDate = first.appointmentAsDate(), Date().distance(to: fDate) <= 10 * 60 {
                                        return true
                                    } else if status2 == .accepted, let secDate = second.appointmentAsDate(), Date().distance(to: secDate) <= 10 * 60 {
                                        return false
                                    }
                                    return first.updatedAtAsDate() > second.updatedAtAsDate()
                                }
                            }
                            value[0].items = sortedValues
                            strongSelf.data.accept(value)
                            strongSelf.isNeedReload.accept(true)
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
                            var participants = value[0].items[index].dialog.sessionParticipants
                            if let index = participants?.firstIndex(where: { $0.userId == userId }) {
                                participants?[index].online = true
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
                    guard let event = event as? AppointmentUpdate else {
                        return
                    }
                    let value = strongSelf.data.value
                    if !value.isEmpty {
                        if let index = value[0].items.lastIndex(where: { $0.dialog._id == event.appointment.dialogId }) {
                            value[0].items[index].dialog.appointmentDate = event.appointment.appointmentDate
                            value[0].items[index].dialog.appointmentStatus = event.appointment.appointmentStatus
                            strongSelf.data.accept(value)
                            AppointmentStore.shared.currentAppointmentsDates = value[0].items.filter { $0.dialog.canAppoint == true && $0.dialog.appointmentDate != nil && $0.dialog.appointmentStatus == .accepted }.compactMap { $0.dialog.appointmentAsDate() }
                            strongSelf.isNeedReload.accept(true)
                        } else {
                            strongSelf.loadData(delay: .milliseconds(500))
                        }
                    }
                default:
                    return
                }
            })
            .subscribe()
            .disposed(by: disposeBag)
    }
    
    func resetLimit() {
        data.accept([])
        offset = 0
        allDialogsLoaded = false
        currentPage = 0
        totalPageCount = 0
    }
    
    func loadData(delay: RxTimeInterval, isNeedRaiseLimit: Bool = false, isNeedReload: Bool = false) {
        guard let userId = UserStore.shared.user.value?._id, !allDialogsLoaded else { return }
        inProgress.accept(true)
        
        NotificationCenter.default.post(name: Notification.Name("checkUserStatus"), object: nil)
        if WidgetVersionManager.shared.isNewWidget {
            currentPage = isNeedRaiseLimit ? currentPage + 1 : currentPage
            if totalPageCount != 0, currentPage > totalPageCount {
                currentPage = totalPageCount
            }
        } else {
            offset = isNeedRaiseLimit ? offset + 20 : offset
        }
        profileApi.getDialogs(userId: userId, type: .Accepted, limit: limit, offset: offset, page: currentPage)?
            .delay(delay, scheduler: MainScheduler.asyncInstance)
            .asObservable()
            .do(onError: { [weak self] error in
                guard let strongSelf = self else { return }
                strongSelf._errors.accept(error as? HTTPSService.API)
            })
            .do(onCompleted: { [weak self] in
                guard let strongSelfthis = self else { return }
                strongSelfthis.inProgress.accept(false)
                strongSelfthis.isNeedReload.accept(isNeedReload)
            })
            .map({ [weak self] (response) -> [Dialog] in
                var data = response.data
                self?.allDialogsLoaded = data.count == 0
                if WidgetVersionManager.shared.isNewWidget {
                    data = response.data.filter({ !$0.archived && $0.status == .Accepted })
                    self?.allDialogsLoaded = response.page == response.pageCount
                }
                let count = (self?.data.value.first?.items.count ?? 0) + data.count
                self?.totalCountObserve.accept(count)
                self?.currentPage = response.page
                self?.totalPageCount = response.pageCount
                AppointmentStore.shared.currentAppointmentsDates = data.filter { $0.canAppoint == true && $0.appointmentDate != nil && $0.appointmentStatus == .accepted }.compactMap { $0.appointmentAsDate() }
                if WidgetVersionManager.shared.isNewWidget {
                    return ActiveViewModel.sortValues(data)
                }
                return data.sorted { first, second in
                    let status1 = first.appointmentStatus
                    let status2 = second.appointmentStatus
                    if status1 == .accepted, let fDate = first.appointmentAsDate(), Date().distance(to: fDate) <= 10 * 60 {
                        return true
                    } else if status2 == .accepted, let secDate = second.appointmentAsDate(), Date().distance(to: secDate) <= 10 * 60 {
                        return false
                    }
                    return first.updatedAtAsDate() > second.updatedAtAsDate()
                }
            })
            .catchAndReturn([])
            .map { dialogs -> [AnimatableSectionModel<String, CellModel>] in
                if dialogs.count != 0 {
                    return [
                        AnimatableSectionModel(model: "", items: dialogs.filter { (dialog: Dialog) -> Bool in
                            dialog.status == .Accepted
                        }.map { CellModel.Accepted($0) })
                    ]
                } else {
                    return [AnimatableSectionModel<String, CellModel>]()
                }
            }
            .subscribe(onNext: { [weak self] (sectionModel) in
                guard let strongSelf = self else {
                    return
                }
                strongSelf.fetchMessages(incomingMessages: sectionModel)
            })
            .disposed(by: disposeBag)
    }
    
    private func fetchMessages(incomingMessages: [AnimatableSectionModel<String, CellModel>]) {
        var value = self.data.value
        if value.first != nil, let items = incomingMessages.first?.items {
            var array = [CellModel]()
            items.forEach { (cellModel) in
                if !value[0].items.contains(where: { $0.dialog._id == cellModel.dialog._id }) {
                    array.append(cellModel)
                } else if let index = value[0].items.firstIndex(where: { $0.dialog._id == cellModel.dialog._id }) {
                    value[0].items[index] = cellModel
                }
            }
            value[0].items.append(contentsOf: array)
            if WidgetVersionManager.shared.isNewWidget {
                value[0].items = ActiveViewModel.sortCellModels(value[0].items)
            } else {
                value[0].items.sort { (model, model1) -> Bool in
                    if let date = model.dialog.appointmentAsDate(),
                       let status = model.dialog.appointmentStatus,
                       status == .accepted {
                        return Date().distance(to: date) >= 10 * 60
                    } else if let date = model1.dialog.appointmentAsDate(),
                              let status =  model1.dialog.appointmentStatus,
                              status == .accepted {
                        return Date().distance(to: date) >= 10 * 60
                    } else {
                        return model.dialog.updatedAtAsDate() > model1.dialog.updatedAtAsDate()
                    }
                }
            }
        }
        self.data.accept(value.isEmpty ? incomingMessages : value)
    }
    
    func startSelecting(from value: Dialog) {
        select(value)
        stateRelay.accept(.selecting)
    }
    
    func select(_ value: Dialog) {
        if !selectedDialogs.contains(where: { $0._id == value._id }) {
            selectedDialogs.append(value)
        } else {
            selectedDialogs.removeAll(where: { $0._id == value._id })
        }
        let index = data.value[0].items.firstIndex(where: { $0.dialog._id == value._id })
        eventRelay.accept(.select(index, selectedDialogs.count))
        if selectedDialogs.isEmpty {
            stateRelay.accept(.initial)
        }
    }
    
    func isSelected(_ dialog: Dialog) -> Bool {
        return selectedDialogs.contains(where: { $0._id == dialog._id })
    }
    
    func endSelect() {
        eventRelay.accept(.delete)
    }
    
    @objc
    func endDialogs() {
        let dialogIds = selectedDialogs.map { $0._id }
        if !dialogIds.isEmpty {
            if WidgetVersionManager.shared.isNewWidget {
                dialogIds.enumerated().forEach { item in
                    let offest = item.offset
                    let element = item.element
                    guard let sessionId = Int(element) else {
                        return
                    }
                    let payload = DeleteSession(sessionId: sessionId)
                    Socket.shared.emitNew(payload: payload) { [weak self] in
                        if offest == dialogIds.count - 1 {
                            self?.cancelSelecting()
                            self?.loadData(delay: .nanoseconds(200))
                        }
                    }
                }
            } else {
                Socket.shared.emit(event: DeleteDialogs(dialogIds: dialogIds), completion: { [weak self] in
                    self?.cancelSelecting()
                    self?.loadData(delay: .nanoseconds(200))
                })
            }
        }
    }
    
    func cancelSelecting() {
        selectedDialogs.removeAll()
        stateRelay.accept(.initial)
    }
    
    func changeStatus() {
        NotificationCenter.default.post(name: ChangeStatusFromAlert, object: nil)
    }
    
    static func sortValues(_ values: [Dialog]) -> [Dialog] {
        return values.sorted { (first: Dialog, second: Dialog) in
//            let firstHasValidState: Bool = first.unreadCount > 0
//            let secondHasValidState: Bool = second.unreadCount > 0
            
//            // Indicates that item has one of flags for sorting (is open or minimized or has vk or email notifications)
//            let firstHasValidSortFlag = firstHasValidState
//            let secondHasValidSortFlag = secondHasValidState
//            
//            // Prioritize non-flag dialogs over flag ones
//            if !firstHasValidSortFlag && secondHasValidSortFlag {
//                return false
//            } else if firstHasValidSortFlag && !secondHasValidSortFlag {
//                return true
//            }
//            
//            // If we have both dialogs with some flags
//            if firstHasValidSortFlag, secondHasValidSortFlag {
//                return first.createdAtAsDate() > second.createdAtAsDate()
//            }

            return first.updatedAtAsDate() > second.updatedAtAsDate()
        }
    }
    
    static func sortCellModels(_ values: [CellModel]) -> [CellModel] {
        return values.sorted { model1, model2 in
            let first = model1.dialog
            let second = model2.dialog
            
//            let firstHasValidState: Bool = first.unreadCount > 0
//            let secondHasValidState: Bool = second.unreadCount > 0
//            
//            // Indicates that item has one of flags for sorting (is open or minimized or has vk or email notifications)
//            let firstHasValidSortFlag = firstHasValidState
//            let secondHasValidSortFlag = secondHasValidState
//
//            // Prioritize non-flag dialogs over flag ones
//            if !firstHasValidSortFlag && secondHasValidSortFlag {
//                return false
//            } else if firstHasValidSortFlag && !secondHasValidSortFlag {
//                return true
//            }
//            
//            // If we have both dialogs with some flags
//            if firstHasValidSortFlag, secondHasValidSortFlag {
//                return first.createdAtAsDate() > second.createdAtAsDate()
//            }

            return first.updatedAtAsDate() > second.updatedAtAsDate()
        }
    }
}

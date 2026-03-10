//
//  HomeViewModelProtocol.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 18.05.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation
import RxCocoa
import RxSwift
import RxDataSources

enum CellModel {
    case Active(Dialog)
    case Accepted(Dialog)
    
    var dialog: Dialog {
        switch self {
        case .Active(let dialog):
            return dialog
        case .Accepted(let dialog):
            return dialog
        }
    }
}

extension CellModel: IdentifiableType, Equatable {
    typealias Identity = Dialog
    
    var identity: Identity {
        self.dialog
    }
    
    static func == (lhs: CellModel, rhs: CellModel) -> Bool {
        lhs.dialog._id == rhs.dialog._id
    }
}

struct DialogsSection {
    var header: String
    var items: [Item]
}

extension DialogsSection: AnimatableSectionModelType {
    typealias Item = CellModel
    
    var identity: String {
        return header
    }
    
    init(original: DialogsSection, items: [Item]) {
        self = original
        self.items = items
    }
}

protocol HomeViewModelProtocol {
    var limit: Int { get set }
    var offset: Int { get set }
    var allDialogsLoaded: Bool { get set }
    var disposeBag: DisposeBag { get }
    var data: BehaviorRelay<[AnimatableSectionModel<String, CellModel>]> { get  set }
    var totalCountObserve: BehaviorRelay<Int> { get set }
    func loadData(delay: RxTimeInterval, isNeedRaiseLimit: Bool, isNeedReload: Bool)
    func getDialog(at indexPath: IndexPath) -> Dialog
    func removeItem(at indexPath: IndexPath)
    func acceptDialog(at indexPath: IndexPath)
    func updatePushIfNeeded()
    
    mutating func resetLimit()
}

extension HomeViewModelProtocol {
    func acceptDialog(at indexPath: IndexPath) { }
    
    func removeItem(at indexPath: IndexPath) {
        
        var sections = data.value
        var currentSection = sections[indexPath.section]
        
        let itemToDelete = currentSection.items[indexPath.row]
        
        currentSection.items.remove(at: indexPath.row)
        sections[indexPath.section] = currentSection
        data.accept(sections)
        
        var dialogId: String
        
        switch itemToDelete {
        case .Active(let dialog), .Accepted(let dialog):
            dialogId = dialog._id
        }
        
        if WidgetVersionManager.shared.isNewWidget, let id = Int(dialogId) {
            let payload = DeleteSession(sessionId: id)
            Socket.shared.emitNew(payload: payload, completion: {
                sections[indexPath.section] = currentSection
                self.data.accept(sections)
            })
        } else {
            Socket.shared.emit(event: DeleteDialogs(dialogIds: [dialogId])) {
                sections[indexPath.section] = currentSection
                self.data.accept(sections)
            }
        }
    }
    
    func getDialog(at indexPath: IndexPath) -> Dialog {
        return data.value[indexPath.section].items[indexPath.row].dialog
    }
    
    mutating func resetLimit() {
        data.accept([])
        offset = 0
        allDialogsLoaded = false
    }
    
    func updatePushIfNeeded() {
        if let delegate = UIApplication.shared.delegate as? AppDelegate {
            if let token = delegate.pushToken, UserStore.shared.isLoggedOut {
                DispatchQueue.global().asyncAfter(deadline: .now() + 1) {
                    AuthApi.shared.updatePushToken(token: token)
                        .do(onCompleted: {
                            UserStore.shared.isLoggedOut = false         
                        })
                        .subscribe()
                        .disposed(by: self.disposeBag)
                }
            }
        }
    }
}

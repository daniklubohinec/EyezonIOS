//
//  TemplateRepliesViewModel.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 12.07.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

class TemplateRepliesViewModel {
    private var user = UserStore.shared.user.value
    private var profileApi = ProfileApi.shared
    public var answerTemplates: [TemplateReply]
    private var _answerTemplatesEvents = BehaviorRelay<Void?>.init(value: nil)
    public var answerTemplatesEvents: Observable<Void>
    private var disposeBag = DisposeBag()
    var isTemplatesEnabled: Bool {
        return UserStore.shared.user.value?.answerTemplatesEnabled ?? false
    }
    
    init() {
        answerTemplates = user?.answerTemplates?.sorted(by: { $0.order < $1.order }) ?? []
        answerTemplatesEvents = _answerTemplatesEvents
            .asObservable()
            .flatMap({ (err) -> Observable<Void> in
                guard let _err = err else {
                    return Observable.empty()
                }
                return Observable.just(_err)
            })
            .share(replay: 1)
        if user?.answerTemplates == nil {
            guard let id = user?._id else {
                return
            }
            profileApi.updateUserWorkingHours(userId: id)
                .asObservable()
                .do(onCompleted: { [weak self] in
                    guard let strongSelf = self else {
                        return
                    }
                    strongSelf._answerTemplatesEvents.accept(())
                })
                .subscribe()
                .disposed(by: disposeBag)
        }
    }
    
    func enableTemplates(_ enable: Bool, completion: (() -> Void)? = nil) {
        guard let id = user?._id else {
            return
        }
        profileApi.updateUserTemplatesStatus(userId: id, templatesEnabled: enable)
            .asObservable()
            .do(onCompleted: { [weak self] in
                guard let strongSelf = self else {
                    return
                }
                strongSelf._answerTemplatesEvents.accept(())
                completion?()
            })
            .subscribe()
            .disposed(by: disposeBag)
    }
    
    func deleteTemplate(index: Int, completion: (() -> Void)? = nil) {
        var templates = answerTemplates
        templates.remove(at: index)
        updateUser(templates: templates, completion: completion)
    }
    
    func updateValue(reply: TemplateReply, completion: (() -> Void)? = nil) {
        var templates = answerTemplates
        if answerTemplates.contains(where: { $0.id == reply.id }),
           let index = answerTemplates.firstIndex(where: { $0.id == reply.id }) {
            templates[index] = reply
        } else {
            templates.insert(reply, at: 0)
        }
        updateUser(templates: templates, completion: completion)
    }
    
    private func updateUser(templates: [TemplateReply], completion: (() -> Void)? = nil) {
        guard let id = user?._id else {
            return
        }
        profileApi.updateUserWorkingHours(userId: id, answerTemplates: templates)
            .asObservable()
            .do(onCompleted: { [weak self] in
                guard let strongSelf = self else {
                    return
                }
                let user = UserStore.shared.user.value
                strongSelf.answerTemplates = user?.answerTemplates?.sorted(by: { $0.order < $1.order }) ?? []
                strongSelf._answerTemplatesEvents.accept(())
                completion?()
            })
            .subscribe()
            .disposed(by: disposeBag)
    }
    
    func setNewIndex(oldIndex: Int, newIndex: Int) {
        let movedReply = answerTemplates[oldIndex]
        answerTemplates.remove(at: oldIndex)
        answerTemplates.insert(movedReply, at: newIndex)
        
        answerTemplates.enumerated().forEach { iteration in
            answerTemplates[iteration.offset].order = iteration.offset
        }
    }
    
    func saveOrder(completion: (() -> Void)? = nil) {
        updateUser(templates: answerTemplates, completion: completion)
    }
}

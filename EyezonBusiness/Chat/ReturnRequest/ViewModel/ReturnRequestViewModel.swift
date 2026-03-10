//
//  ReturnRequestViewModel.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 18.02.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import Foundation
import RxCocoa
import RxSwift

class ReturnRequestViewModel {
    let dialog: Dialog
    
    init(dialog: Dialog) {
        self.dialog = dialog
    }
    
    func returnRequest(with text: String, completion: @escaping () -> Void) {
        emitReturnRequest(text: text) {
            completion()
        }
    }
    
    private func emitReturnRequest(text: String, completion: @escaping () -> Void) {
        guard let user = UserStore.shared.user.value else {
            return
        }
        let returnEvent = ReturnRequestEvent(dialogId: dialog._id, requestReturnedText: text)
        let socketMessage = SocketMessage()
        socketMessage.userId = user._id
        socketMessage.dialogId = dialog._id
        socketMessage.highlight = MessageHighlight.returned.rawValue
        Socket.shared.emit(event: SendMessageEvent(message: socketMessage)) {
            Socket.shared.emit(event: returnEvent) {
                completion()
            }
        }
    }
}

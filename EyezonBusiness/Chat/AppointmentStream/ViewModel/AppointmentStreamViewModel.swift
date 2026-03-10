//
//  AppointmentStreamViewModel.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 18.04.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import Foundation
import RxCocoa
import RxSwift

enum AppointmentEvent {
    case initial
    case scheduleSuccess
}

class AppointmentStreamViewModel {
    let eventsRelay = BehaviorRelay<AppointmentEvent>(value: .initial)
    private let socket = Socket.shared
    let dialog: Dialog
    
    init(dialog: Dialog) {
        self.dialog = dialog
    }
    
    func scheduledStream(at time: String) {
        let appointment = Appointment(status: .suggested, date: time, dialogId: dialog._id)
        socket.emit(event: SetAppointment(appointment: appointment)) { [weak self] in
            guard let user = UserStore.shared.user.value, let strongSelf = self else {
                return
            }
            let socketMessage = SocketMessage()
            socketMessage.userId = user._id
            socketMessage.dialogId = strongSelf.dialog._id
            socketMessage.highlight = MessageHighlight.appointmentRequest.rawValue
            socketMessage.messageText = ""
            strongSelf.socket.emit(event: SendMessageEvent(message: socketMessage))
            strongSelf.eventsRelay.accept(.scheduleSuccess)
        }
    }
}

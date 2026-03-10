//
//  CartEnums.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 19.11.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import Foundation

enum PutInCart: String, Codable {
    case streamer = "STREAMER_REQUESTED"
    case client = "CLIENT_REQUESTED"
    case accepted = "ACCEPTED"
    case declined = "DECLINED"
    case canceled = "CANCELLED"
    case requested = "REQUESTED"
}

enum MessageHighlight: String, Codable {
    case success = "SUCCESS"
    case fail = "FAIL"
    case streamerRequest = "STREAMER_PUT_IN_CART_REQUEST"
    case returned = "RETURNED"
    case accepted = "ACCEPTED"
    case appointmentRequest = "APPOINTMENT_STREAMER_REQUEST"
    case appointmentAccepted = "APPOINTMENT_CLIENT_ACCEPTED"
    case appointmentRejected = "APPOINTMENT_CLIENT_DECLINED"
    case appointmentCanceled = "APPOINTMENT_CLIENT_CANCELLED"
    case guestJoined = "GUEST_JOINED"
    case dialogInvitation = "DIALOG_INVITATION"
    case personalDataRequested = "PERSONAL_DATA_REQUESTED"
    case personalDataAccepted = "PERSONAL_DATA_ACCEPTED"
    case personalDataDeclined = "PERSONAL_DATA_DECLINED"
    case personalDataAcceptedWithoutInfo = "PERSONAL_DATA_ACCEPTED_WITHOUT_INFO"
    
    var title: String {
        switch self {
        case .appointmentRequest:
            return "appointmentRequestedTitle".localizedFromJSON
        case .appointmentAccepted:
            return "appointmentAcceptedTitle".localizedFromJSON
        case .appointmentCanceled:
            return "appointmentCanceledTitle".localizedFromJSON
        case .appointmentRejected:
            return "appointmentRejected".localizedFromJSON
        case .guestJoined:
            return "guestJoinedTitle".localizedFromJSON
        case .personalDataRequested:
            return ""
        default:
            return ""
        }
    }
    
    var subtitle: String {
        switch self {
        case .appointmentRequest:
            return "appointmentRequestedSubtitle".localizedFromJSON
        case .appointmentAccepted:
            return "appointmentAcceptedSubtitle".localizedFromJSON
        case .appointmentCanceled, .appointmentRejected:
            return "appointmentCanceledSubtitle".localizedFromJSON
        case .personalDataRequested:
            return "personalDataRequested".localizedFromJSON
        default:
            return ""
        }
    }
    
    var isPersonalDataHiglights: Bool {
        self == .personalDataAcceptedWithoutInfo || self == .personalDataAccepted || self == .personalDataDeclined || self == .personalDataRequested
    }
}

enum AppointmentStatus: String, Codable {
    case accepted = "ACCEPTED"
    case declined = "DECLINED"
    case canceled = "CANCELLED"
    case expired = "EXPIRED"
    case suggested = "SUGGESTED"
}

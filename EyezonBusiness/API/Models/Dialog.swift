//
//  Dialog.swift
//  EyezonBusiness
//
//  Created by  MoreBlood on 7/27/19.
//  Copyright © 2019 Eyezon. All rights reserved.
//

import Foundation

struct PersonalDataForm: Codable {
    let email: Bool
    let phone: Bool
    let name: Bool
    
    var isEmpty: Bool {
        return !email && !phone && !name
    }
}

enum DialogType: String, Codable, Hashable {
    case Active = "ACTIVE"
    case Accepted = "ACCEPTED"
    case Rejected = "REJECTED"
}

class Dialog: Codable {
    
    var _id: String = ""
    var updatedAt: String = ""
    var createdAt: String = ""
    var status: DialogType = .Active
    var client: String = ""
    var title: String = ""
    var websiteUrl: String = ""
    var productUrl: String = ""
    var streamingBackend: String = ""
    var recordsUrl: String = ""
    var button: String = ""
    var description: String = ""
    var worker: String = ""
    var messages: [String] = []
    var unreadCount: Int = 0
    var isDeleted = false
    var isSpamReported = false
    var isClientOnline = false
    var notifications: DialogNotifications?
    var canPutInCart = false
    var canVideoRequest = false
    var countdown: Int64 = 59990
    var timerHasGone: Bool {
        let currentTime = Date().currentTimeMillis()
        let createdAt = createdAtAsDate().currentTimeMillis()
        return currentTime - createdAt > countdown
    }
    var requestReturned: Bool?
    var requestReturnedText: String?
    var workersHistory = [WorkerHistoryItem]()
    var canAppoint: Bool?
    var clientTimeZone: String?
    var appointmentDate: String?
    var appointmentStatus: AppointmentStatus?
    var updateAsDate: Date {
        updatedAtAsDate()
    }
    var _appointmentAsDate: Date? {
        appointmentAsDate()
    }
    var guests: [String] = []
    var clientId: String?
    var isCoopChat: Bool {
        if WidgetVersionManager.shared.isNewWidget {
            return guests.count > 1
        }
        return !guests.isEmpty
    }
    /// Eyezon 2.0 Fields
    var id: Int?
    var streamId: Int?
    var buttonId: Int?
    var linkId: Int?
    var archived: Bool = false
    var state: DialogType?
    var sessionParticipants: [Participant]? {
        didSet(newValue) {
            if WidgetVersionManager.shared.isNewWidget,
               let participants = newValue?.filter({ $0.type != .STREAMER }) {
                guests = participants.compactMap({ "\($0.userId)" })
            }
        }
    }
    var personalDataForm: PersonalDataForm?
    var personalDataShare: Bool = false
    var twoWayStreamingEnabled: Bool = false
    var putInCartEnabled: Bool = false
    var newMessages: Int = 0
    var vkNotifications = false
    var emailNotifications = false

    init() {
    }
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        _id = try container.decodeIfPresent(String.self, forKey: ._id) ?? ""
        updatedAt = (try? container.decode(String.self, forKey: .updatedAt)) ?? ""
        createdAt = (try? container.decode(String.self, forKey: .createdAt)) ?? ""
        status = (try? container.decode(DialogType.self, forKey: .status)) ?? .Active
        client = (try? container.decode(String.self, forKey: .client)) ?? ""
        title = (try? container.decode(String.self, forKey: .title)) ?? ""
        websiteUrl = (try? container.decode(String.self, forKey: .websiteUrl)) ?? ""
        productUrl = (try? container.decode(String.self, forKey: .productUrl)) ?? ""
        streamingBackend = (try? container.decode(String.self, forKey: .streamingBackend)) ?? ""
        recordsUrl = (try? container.decode(String.self, forKey: .recordsUrl)) ?? ""
        button = (try? container.decode(String.self, forKey: .button)) ?? ""
        description = (try? container.decode(String.self, forKey: .description)) ?? ""
        worker = (try? container.decode(String.self, forKey: .worker)) ?? ""
        messages = (try? container.decode([String].self, forKey: .messages)) ?? []
        unreadCount = (try? container.decode(Int.self, forKey: .unreadCount)) ?? 0
        isDeleted = (try? container.decode(Bool.self, forKey: .isDeleted)) ?? false
        isSpamReported = (try? container.decode(Bool.self, forKey: .isSpamReported)) ?? false
        isClientOnline =  (try? container.decode(Bool.self, forKey: .isClientOnline)) ?? false
        canPutInCart =  (try? container.decode(Bool.self, forKey: .canPutInCart)) ?? false
        canVideoRequest =  (try? container.decode(Bool.self, forKey: .canVideoRequest)) ?? false
        countdown = try container.decodeIfPresent(Int64.self, forKey: .countdown) ?? 59990
        notifications = try? container.decode(DialogNotifications.self, forKey: .notifications)
        requestReturned = try container.decodeIfPresent(Bool.self, forKey: .requestReturned)
        requestReturnedText = try container.decodeIfPresent(String.self, forKey: .requestReturnedText)
        workersHistory = try container.decodeIfPresent([WorkerHistoryItem].self, forKey: .workersHistory) ?? []
        canAppoint = try container.decodeIfPresent(Bool.self, forKey: .canAppoint)
        clientTimeZone = try container.decodeIfPresent(String.self, forKey: .clientTimeZone)
        appointmentDate = try container.decodeIfPresent(String.self, forKey: .appointmentDate)
        appointmentStatus = try container.decodeIfPresent(AppointmentStatus.self, forKey: .appointmentStatus)
        guests = try container.decodeIfPresent([String].self, forKey: .guests) ?? []
        clientId = try container.decodeIfPresent(String.self, forKey: .clientId)
        /// Eyezon 2.0
        id = try container.decodeIfPresent(Int.self, forKey: .id)
        streamId = try container.decodeIfPresent(Int.self, forKey: .streamId)
        buttonId = (try? container.decode(Int.self, forKey: .buttonId)) ?? 0
        linkId = (try? container.decode(Int.self, forKey: .linkId)) ?? 0
        archived = try container.decodeIfPresent(Bool.self, forKey: .archived) ?? false
        state = try container.decodeIfPresent(DialogType.self, forKey: .state)
        sessionParticipants = try container.decodeIfPresent([Participant].self, forKey: .sessionParticipants)
        personalDataForm = try container.decodeIfPresent(PersonalDataForm.self, forKey: .personalDataForm)
        personalDataShare = try container.decodeIfPresent(Bool.self, forKey: .personalDataShare) ?? false
        twoWayStreamingEnabled = try container.decodeIfPresent(Bool.self, forKey: .twoWayStreamingEnabled) ?? false
        newMessages = (try? container.decode(Int.self, forKey: .newMessages)) ?? 0
        putInCartEnabled = try container.decodeIfPresent(Bool.self, forKey: .putInCartEnabled) ?? false
        vkNotifications = try container.decodeIfPresent(Bool.self, forKey: .vkNotifications) ?? false
        emailNotifications = try container.decodeIfPresent(Bool.self, forKey: .emailNotifications) ?? false
        if let id = id {
            _id = "\(id)"
            if let state = self.state {
                status = state
            }
            canVideoRequest = true
            canPutInCart = true
        }
        if let participants = sessionParticipants?.filter({ $0.type != .STREAMER }) {
            guests = participants.compactMap({ "\($0.userId)" })
        }
        if let participant = sessionParticipants?.first(where: { $0.type == .CLIENT }) {
            client = "\(participant.userId)"
        }
    }
}

extension Dialog: Hashable {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(_id)
        hasher.combine(updatedAt)
        hasher.combine(createdAt)
        hasher.combine(status)
        hasher.combine(client)
        hasher.combine(title)
        hasher.combine(websiteUrl)
        hasher.combine(productUrl)
        hasher.combine(streamingBackend)
        hasher.combine(recordsUrl)
        hasher.combine(button)
        hasher.combine(description)
        hasher.combine(worker)
        hasher.combine(messages)
        hasher.combine(unreadCount)
        hasher.combine(isDeleted)
        hasher.combine(isSpamReported)
        hasher.combine(isClientOnline)
        hasher.combine(canPutInCart)
        hasher.combine(putInCartEnabled)
        hasher.combine(canVideoRequest)
        hasher.combine(twoWayStreamingEnabled)
        hasher.combine(newMessages)
        hasher.combine(countdown)
        hasher.combine(requestReturned)
        hasher.combine(requestReturnedText)
        hasher.combine(workersHistory)
        if let notifications = notifications {
            hasher.combine(notifications)
        }
        if !guests.isEmpty {
            hasher.combine(guests)
        }
        if let clientId = clientId {
            hasher.combine(clientId)
        }
    }
    
    // swiftlint:disable cyclomatic_complexity
    public static func == (lhs: Dialog, rhs: Dialog) -> Bool {
        if lhs === rhs {
            return true
        }
        if type(of: lhs) != type(of: rhs) {
            return false
        }
        if lhs._id != rhs._id {
            return false
        }
        if lhs.updatedAt != rhs.updatedAt {
            return false
        }
        if lhs.createdAt != rhs.createdAt {
            return false
        }
        if lhs.status != rhs.status {
            return false
        }
        if lhs.client != rhs.client {
            return false
        }
        if lhs.title != rhs.title {
            return false
        }
        if lhs.websiteUrl != rhs.websiteUrl {
            return false
        }
        if lhs.productUrl != rhs.productUrl {
            return false
        }
        if lhs.streamingBackend != rhs.streamingBackend {
            return false
        }
        if lhs.recordsUrl != rhs.recordsUrl {
            return false
        }
        if lhs.button != rhs.button {
            return false
        }
        if lhs.description != rhs.description {
            return false
        }
        if lhs.worker != rhs.worker {
            return false
        }
        if lhs.messages != rhs.messages {
            return false
        }
        if lhs.unreadCount != rhs.unreadCount {
            return false
        }
        if lhs.isDeleted != rhs.isDeleted {
            return false
        }
        if lhs.isSpamReported != rhs.isSpamReported {
            return false
        }
        if lhs.isClientOnline != rhs.isClientOnline {
            return false
        }
        if lhs.canPutInCart != rhs.canPutInCart {
            return false
        }
        if lhs.putInCartEnabled != rhs.putInCartEnabled {
            return false
        }
        if lhs.canVideoRequest != rhs.canVideoRequest {
            return false
        }
        if lhs.twoWayStreamingEnabled != rhs.twoWayStreamingEnabled {
            return false
        }
        if lhs.newMessages != rhs.newMessages {
            return false
        }
        if lhs.countdown != rhs.countdown {
            return false
        }
        if lhs.notifications != rhs.notifications {
            return false
        }
        if lhs.requestReturned != rhs.requestReturned {
            return false
        }
        if lhs.requestReturnedText != rhs.requestReturnedText {
            return false
        }
        if lhs.workersHistory != rhs.workersHistory {
            return false
        }
        if lhs.guests != rhs.guests {
            return false
        }
        if lhs.clientId != rhs.clientId {
            return false
        }
        return true
    }
}

extension Dialog {
    func trimdStreamUrl() -> String {
        return streamingBackend.trim()
    }
    
    func trimdPublishingUrl() -> String {
        return recordsUrl.trim()
    }
    
    func updatedAtAsDate() -> Date {
        let isoDate = self.updatedAt
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ"
        var localeId = dateFormatter.locale.identifier
        if !localeId.hasSuffix("_POSIX") {
            localeId = localeId.appending("_POSIX")
            dateFormatter.locale = Locale(identifier: localeId)
        }
        return dateFormatter.date(from: isoDate) ?? Date()
    }
    
    func createdAtAsDate() -> Date {
        let isoDate = self.createdAt
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ"
        var localeId = dateFormatter.locale.identifier
        if !localeId.hasSuffix("_POSIX") {
            localeId = localeId.appending("_POSIX")
            dateFormatter.locale = Locale(identifier: localeId)
        }
        return dateFormatter.date(from: isoDate) ?? Date()
    }
    
    func appointmentAsDate() -> Date? {
        guard let dateString = appointmentDate else {
            return nil
        }
        let isoDate = dateString
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ"
        var localeId = dateFormatter.locale.identifier
        if !localeId.hasSuffix("_POSIX") {
            localeId = localeId.appending("_POSIX")
            dateFormatter.locale = Locale(identifier: localeId)
        }
        dateFormatter.timeZone = TimeZone.autoupdatingCurrent
        return dateFormatter.date(from: isoDate) ?? Date()
    }
    
    func appointmentString() -> String {
        guard let appointmentDate = self.appointmentDate else {
            return ""
        }
        let isoDate = appointmentDate
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ"
        var localeId = dateFormatter.locale.identifier
        if !localeId.hasSuffix("_POSIX") {
            localeId = localeId.appending("_POSIX")
            dateFormatter.locale = Locale(identifier: localeId)
        }
        guard let date = dateFormatter.date(from: isoDate) else {
            return ""
        }
        if !Date().is24Hour() {
            dateFormatter.dateFormat = "dd MMMM h:mm a"
        } else {
            dateFormatter.dateFormat = "dd MMMM HH:mm"
        }
        let dateString = dateFormatter.string(from: date)
        let phrase = appointmentStatus == .expired ? "appointmentWasScheduled".localizedFromJSON + " \(dateString)" : "appointmentIsScheduled".localizedFromJSON + " \(dateString)"
        return phrase
    }
}

class WorkerHistoryItem: Codable, Equatable, Hashable {
    var workerId: String?
    var number: Int?
    
    static func == (lhs: WorkerHistoryItem, rhs: WorkerHistoryItem) -> Bool {
        return lhs.workerId == rhs.workerId
    }
    
    public func hash(into hasher: inout Hasher) {
        hasher.combine(workerId)
        hasher.combine(number)
    }
}

class Appointment: Codable, Equatable, Hashable {
    var appointmentStatus: AppointmentStatus
    var appointmentDate: String
    var dialogId: String
    
    init(status: AppointmentStatus, date: String, dialogId: String) {
        self.appointmentStatus = status
        self.appointmentDate = date
        self.dialogId = dialogId
    }
    static func == (lhs: Appointment, rhs: Appointment) -> Bool {
        return lhs.appointmentStatus == rhs.appointmentStatus
            && lhs.dialogId == rhs.dialogId
            && lhs.appointmentDate == rhs.appointmentDate
    }
    
    public func hash(into hasher: inout Hasher) {
        hasher.combine(appointmentStatus)
        hasher.combine(appointmentDate)
        hasher.combine(dialogId)
    }
}

struct AppointmentShowUpPayload: Codable {
    var dialogId: String
    var streamerId: String
    var apointmentDate: String
}

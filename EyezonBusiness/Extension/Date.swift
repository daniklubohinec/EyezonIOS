//
// Created by Pavel Kuhayeu on 9/25/19.
// Copyright (c) 2019 Eyezon. All rights reserved.
//

import Foundation

extension Date {
    func timeAgo() -> String {
        let calendar = Calendar.current
        let now = Date()
        let earliest = self < now ? self : now
        let latest = self > now ? self : now
        
        let unitFlags: Set<Calendar.Component> = [.minute, .hour, .day, .weekOfMonth, .month, .year, .second]
        let components: DateComponents = calendar.dateComponents(unitFlags, from: earliest, to: latest)
        
        let year = components.year ?? 0
        let month = components.month ?? 0
        let weekOfMonth = components.weekOfMonth ?? 0
        let day = components.day ?? 0
        let hour = components.hour ?? 0
        let minute = components.minute ?? 0
        let second = components.second ?? 0
        
        switch (year, month, weekOfMonth, day, hour, minute, second) {
        case (let year, _, _, _, _, _, _) where year >= 5: return "\(year) " + "yearAgo5".localizedFromJSON
        case (let year, _, _, _, _, _, _) where year > 0: return "\(year) " + "yearAgo".localizedFromJSON
        case (_, let month, _, _, _, _, _) where month > 0: return "\(timeDayMounth())"
        case (_, _, let weekOfMonth, _, _, _, _) where weekOfMonth > 0: return "\(timeDayMounth())"
        case (_, _, _, let day, _, _, _) where day > 1: return "\(timeDayMounth())"
        case (_, _, _, _, let hour, _, _) where hour >= 0: return "\(timeHourMinutes())"
        default: return "justNow".localizedFromJSON
        }
    }
    
    func timeHourMinutes() -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "HH:mm"
        var date = self
        if !is24Hour() {
            dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ"
            dateFormatter.timeZone = TimeZone.autoupdatingCurrent
            dateFormatter.locale = Locale(identifier: "en_US_POSIX")
            date = dateFormatter.date(from: _24Format) ?? self
            dateFormatter.dateFormat = "hh:mm a"
        }
        return dateFormatter.string(from: date)
    }
    
    func timeDayMounth() -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "dd.MM"
        var date = self
        if !is24Hour() {
            dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ"
            dateFormatter.timeZone = TimeZone.autoupdatingCurrent
            dateFormatter.locale = Locale(identifier: "en_US_POSIX")
            date = dateFormatter.date(from: _24Format) ?? self
            dateFormatter.dateFormat = "MM.dd"
        }
        return dateFormatter.string(from: date)
    }
    
    func currentTimeMillis() -> Int64 {
        Int64(self.timeIntervalSince1970 * 1000)
    }
    
    private var _24Format: String {
        let dateFormatter = DateFormatter()
        dateFormatter.timeZone = TimeZone(abbreviation: "UTC")!
        dateFormatter.locale = Locale(identifier: "en_US_POSIX")
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ"
        return dateFormatter.string(from: self)
    }
    
    func toString() -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ"
        var string = dateFormatter.string(from: self)
        if !is24Hour() {
            string = _24Format
        }
        return string
    }
    
    func is24Hour() -> Bool {
        let dateFormat = DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: Locale.current)!
        return dateFormat.firstIndex(of: "a") == nil
    }
    
    static func from(currentTimeMillis time: Int64) -> Date {
        Date(timeIntervalSince1970: TimeInterval(time / 1000))
    }
    
    public func round(precision: TimeInterval) -> Date {
        return round(precision: precision, rule: .toNearestOrAwayFromZero)
    }
    
    public func ceil(precision: TimeInterval) -> Date {
        return round(precision: precision, rule: .up)
    }
    
    public func floor(precision: TimeInterval) -> Date {
        return round(precision: precision, rule: .down)
    }
    
    private func round(precision: TimeInterval, rule: FloatingPointRoundingRule) -> Date {
        let seconds = (self.timeIntervalSinceReferenceDate / precision).rounded(rule) *  precision
        return Date(timeIntervalSinceReferenceDate: seconds)
    }
    
    static var tomorrow: Date { return Date().tomorrowDate }
    static var afterTomorrow: Date { return Date().afterTomorrowDate }
    static var dayAfterTomorrow: Date { return Date().dayAfterTomorrowDate }
    var tomorrowDate: Date {
        return Calendar.current.date(byAdding: .day, value: 1, to: noon) ?? Date()
    }
    var afterTomorrowDate: Date {
        return Calendar.current.date(byAdding: .day, value: 2, to: noon) ?? Date()
    }
    var dayAfterTomorrowDate: Date {
        return Calendar.current.date(byAdding: .day, value: 3, to: noon) ?? Date()
    }
    var noon: Date {
        return Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: self) ?? Date()
    }
        
    static func -(recent: Date, previous: Date) -> (month: Int?, day: Int?, hour: Int?, minute: Int?, second: Int?) {
        let day = Calendar.current.dateComponents([.day], from: previous, to: recent).day
        let month = Calendar.current.dateComponents([.month], from: previous, to: recent).month
        let hour = Calendar.current.dateComponents([.hour], from: previous, to: recent).hour
        let minute = Calendar.current.dateComponents([.minute], from: previous, to: recent).minute
        let second = Calendar.current.dateComponents([.second], from: previous, to: recent).second

        return (month: month, day: day, hour: hour, minute: minute, second: second)
    }
}

extension TimeZone {
    func timeZoneOffsetInHours() -> String {
        let hours = secondsFromGMT() / 3600
        let minutes = abs(secondsFromGMT()/60) % 60
        let timeZoneString = String(format: "%+.2d:%.2d", hours, minutes)
        return timeZoneString
    }
}

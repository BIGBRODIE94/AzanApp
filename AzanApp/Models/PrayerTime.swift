//
//  PrayerTime.swift
//  AzanApp
//

import Foundation

struct PrayerTime: Identifiable {
    let id = UUID()
    let name: String
    let date: Date
    var timeZone: TimeZone
    
    init(name: String, date: Date, timeZone: TimeZone = TimeZone(identifier: "America/New_York")!) {
        self.name = name
        self.date = date
        self.timeZone = timeZone
    }
    
    var timeString: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.timeZone = timeZone
        return formatter.string(from: date)
    }
}

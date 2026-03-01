//
//  NotificationManager.swift
//  AzanApp
//

import Foundation
import UserNotifications

class NotificationManager {
    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error = error {
                print("Notification permission error: \(error)")
            }
        }
    }
    
    func schedulePrayerNotifications(prayerTimes: [PrayerTime]) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: prayerTimes.map { $0.name })
        
        let content = UNMutableNotificationContent()
        content.sound = .default
        content.categoryIdentifier = "PRAYER_TIME"
        
        for prayer in prayerTimes {
            guard prayer.date > Date() else { continue }
            
            content.title = "\(prayer.name) Prayer Time"
            content.body = "Time for \(prayer.name) prayer. Assalatu khairum minan naum."
            
            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: prayer.date
            )
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(identifier: prayer.name, content: content, trigger: trigger)
            
            UNUserNotificationCenter.current().add(request)
        }
    }
}

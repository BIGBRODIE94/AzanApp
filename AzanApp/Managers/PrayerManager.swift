//
//  PrayerManager.swift
//  AzanApp
//

import Foundation
import Adhan
import UserNotifications

@MainActor
class PrayerManager: ObservableObject {
    @Published var prayerTimes: [PrayerTime] = []
    @Published var nextPrayer: PrayerTime?
    
    private let notificationManager = NotificationManager()
    private let audioManager = AudioManager()
    private let locationStore: LocationStore
    private let calculationStore: CalculationMethodStore
    
    init(locationStore: LocationStore, calculationStore: CalculationMethodStore) {
        self.locationStore = locationStore
        self.calculationStore = calculationStore
    }
    
    func loadPrayerTimes() {
        let loc = locationStore.location
        let coords = Adhan.Coordinates(latitude: loc.latitude, longitude: loc.longitude)
        guard let tz = TimeZone(identifier: loc.timeZoneIdentifier) else { return }
        
        let cal = Calendar(identifier: .gregorian)
        let dateComponents = cal.dateComponents([.year, .month, .day], from: Date())
        
        let params = calculationStore.calculationParameters
        guard let prayers = PrayerTimes(
            coordinates: coords,
            date: dateComponents,
            calculationParameters: params
        ) else { return }
        
        prayerTimes = [
            PrayerTime(name: "Fajr", date: prayers.fajr, timeZone: tz),
            PrayerTime(name: "Dhuhr", date: prayers.dhuhr, timeZone: tz),
            PrayerTime(name: "Asr", date: prayers.asr, timeZone: tz),
            PrayerTime(name: "Maghrib", date: prayers.maghrib, timeZone: tz),
            PrayerTime(name: "Isha", date: prayers.isha, timeZone: tz)
        ]
        
        let now = Date()
        nextPrayer = prayerTimes.first { $0.date > now }
        
        notificationManager.schedulePrayerNotifications(prayerTimes: prayerTimes)
    }
    
    func requestNotificationPermission() {
        notificationManager.requestPermission()
    }
    
    func playAdhanForTest() {
        audioManager.playAdhan()
    }
}

//
//  AzanAppApp.swift
//  AzanApp
//
//  Islamic Prayer Time & Adhan App — Worldwide
//

import SwiftUI

@main
struct AzanAppApp: App {
    @StateObject private var locationStore = LocationStore()
    @StateObject private var calculationStore = CalculationMethodStore()
    @StateObject private var onboardingStore = OnboardingStore()
    @StateObject private var prayerManager: PrayerManager
    
    init() {
        let loc = LocationStore()
        let calc = CalculationMethodStore()
        _locationStore = StateObject(wrappedValue: loc)
        _calculationStore = StateObject(wrappedValue: calc)
        _prayerManager = StateObject(wrappedValue: PrayerManager(locationStore: loc, calculationStore: calc))
    }
    
    var body: some Scene {
        WindowGroup {
            Group {
                if onboardingStore.hasCompletedOnboarding {
                    ContentView(locationStore: locationStore, calculationStore: calculationStore)
                        .environmentObject(prayerManager)
                } else {
                    IntroView(hasCompletedOnboarding: $onboardingStore.hasCompletedOnboarding)
                }
            }
            .animation(.easeInOut, value: onboardingStore.hasCompletedOnboarding)
        }
    }
}

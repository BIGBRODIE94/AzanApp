//
//  ContentView.swift
//  AzanApp
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var prayerManager: PrayerManager
    @ObservedObject var locationStore: LocationStore
    @ObservedObject var calculationStore: CalculationMethodStore
    @State private var showingSettings = false
    @State private var showingLocationPicker = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 0) {
                        locationHeader
                        prayerTimesCard
                        nextPrayerCard
                        playAdhanButton
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle("Azan")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.body)
                    }
                }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView(locationStore: locationStore, calculationStore: calculationStore)
                    .environmentObject(prayerManager)
            }
            .sheet(isPresented: $showingLocationPicker) {
                LocationPickerView(locationStore: locationStore)
                    .onDisappear { prayerManager.loadPrayerTimes() }
            }
            .onAppear {
                prayerManager.loadPrayerTimes()
                prayerManager.requestNotificationPermission()
            }
        }
    }
    
    private var locationHeader: some View {
        Button {
            showingLocationPicker = true
        } label: {
            HStack {
                Image(systemName: "location.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.teal)
                VStack(alignment: .leading, spacing: 2) {
                    Text(locationStore.location.displayName)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                    Text(locationStore.location.coordinatesDisplay)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .padding(.top, 8)
        .padding(.bottom, 16)
    }
    
    private var prayerTimesCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Today's Prayer Times")
                .font(.headline)
                .foregroundColor(.secondary)
                .padding(.bottom, 12)
            
            VStack(spacing: 0) {
                ForEach(Array(prayerManager.prayerTimes.enumerated()), id: \.element.id) { index, prayer in
                    HStack {
                        Text(prayer.name)
                            .fontWeight(.medium)
                        Spacer()
                        Text(prayer.timeString)
                            .font(.system(.body, design: .rounded))
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 14)
                    if index < prayerManager.prayerTimes.count - 1 {
                        Divider()
                            .padding(.leading, 0)
                    }
                }
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(.bottom, 16)
    }
    
    @ViewBuilder
    private var nextPrayerCard: some View {
        if let next = prayerManager.nextPrayer {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Next Prayer")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(next.name) at \(next.timeString)")
                        .fontWeight(.semibold)
                }
                Spacer()
                Image(systemName: "clock.fill")
                    .foregroundStyle(.teal.opacity(0.8))
            }
            .padding()
            .background(
                LinearGradient(
                    colors: [
                        Color.teal.opacity(0.15),
                        Color.teal.opacity(0.08)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .padding(.bottom, 16)
        }
    }
    
    private var playAdhanButton: some View {
        Button {
            prayerManager.playAdhanForTest()
        } label: {
            HStack {
                Image(systemName: "speaker.wave.2.fill")
                Text("Play Adhan Now")
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.teal)
            .foregroundColor(.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

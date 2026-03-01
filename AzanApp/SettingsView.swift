//
//  SettingsView.swift
//  AzanApp
//

import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var prayerManager: PrayerManager
    @ObservedObject var locationStore: LocationStore
    @ObservedObject var calculationStore: CalculationMethodStore
    @State private var showingLocationPicker = false
    
    var body: some View {
        NavigationStack {
            List {
                Section("Location") {
                    Button {
                        showingLocationPicker = true
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(locationStore.location.displayName)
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
                    }
                }
                
                Section("Calculation Method") {
                    ForEach(CalculationMethodOption.options) { option in
                        Button {
                            calculationStore.selectedId = option.id
                            prayerManager.loadPrayerTimes()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(option.name)
                                        .foregroundColor(.primary)
                                    Text(option.region)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                if calculationStore.selectedId == option.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.teal)
                                }
                            }
                        }
                    }
                }
                
                Section("About") {
                    Text("Prayer times are calculated using high-precision astronomical algorithms. Choose the calculation method that matches your region or mosque.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showingLocationPicker) {
                LocationPickerView(locationStore: locationStore)
                    .onDisappear { prayerManager.loadPrayerTimes() }
            }
        }
    }
}

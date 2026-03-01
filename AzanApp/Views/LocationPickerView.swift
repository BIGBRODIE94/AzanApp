//
//  LocationPickerView.swift
//  AzanApp
//

import SwiftUI

struct LocationPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var locationStore: LocationStore
    @StateObject private var locationManager = LocationManager()
    @State private var searchText = ""
    @State private var searchResults: [SavedLocation] = []
    @State private var searchTask: Task<Void, Never>?
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                List {
                    Section {
                        HStack {
                            Image(systemName: "magnifyingglass")
                                .foregroundStyle(.secondary)
                            TextField("City, zip code, or coordinates (e.g. 20170, M5H 2N2, London UK)", text: $searchText)
                                .textInputAutocapitalization(.words)
                                .onChange(of: searchText) { _, newValue in
                                    searchTask?.cancel()
                                    searchTask = Task {
                                        try? await Task.sleep(nanoseconds: 500_000_000)
                                        guard !Task.isCancelled else { return }
                                        if !newValue.isEmpty {
                                            let results = await locationManager.searchCity(newValue) ?? []
                                            guard !Task.isCancelled else { return }
                                            searchResults = results
                                        } else {
                                            searchResults = []
                                        }
                                    }
                                }
                        }
                        if locationManager.authorizationStatus == .authorizedWhenInUse ||
                           locationManager.authorizationStatus == .authorizedAlways {
                            Button {
                                Task {
                                    if let loc = locationManager.currentLocation {
                                        if let saved = await locationManager.reverseGeocode(location: loc) {
                                            locationStore.location = saved
                                            dismiss()
                                        }
                                    } else {
                                        locationManager.requestLocation()
                                        for _ in 0..<30 {
                                            try? await Task.sleep(nanoseconds: 500_000_000)
                                            if let loc = locationManager.currentLocation,
                                               let saved = await locationManager.reverseGeocode(location: loc) {
                                                locationStore.location = saved
                                                dismiss()
                                                break
                                            }
                                        }
                                    }
                                }
                            } label: {
                                Label("Use My Location", systemImage: "location.fill")
                            }
                        } else {
                            Button {
                                locationManager.requestLocation()
                            } label: {
                                Label("Enable Location Access", systemImage: "location.fill")
                            }
                        }
                    }
                    
                    if locationManager.isSearching {
                        Section {
                            HStack {
                                ProgressView()
                                Text("Searching...")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    
                    if !searchText.isEmpty, searchResults.isEmpty, !locationManager.isSearching {
                        Section {
                            Text("Tip: US zip (20170), Canada postal (M5H 2N2), city + country (London UK), or coordinates (38.97, -77.39)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    if !searchResults.isEmpty {
                        Section("Search Results") {
                            ForEach(searchResults, id: \.displayName) { loc in
                                Button {
                                    locationStore.location = loc
                                    dismiss()
                                } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(loc.displayName)
                                            .fontWeight(.medium)
                                            .foregroundColor(.primary)
                                        Text(loc.coordinatesDisplay)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                        }
                    }
                    
                    Section("Current Location") {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(locationStore.location.displayName)
                                    .fontWeight(.medium)
                                Text(locationStore.location.coordinatesDisplay)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.accentColor)
                        }
                    }
                }
            }
            .navigationTitle("Choose Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                locationManager.requestLocation()
            }
        }
    }
}

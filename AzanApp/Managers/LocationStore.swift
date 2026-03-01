//
//  LocationStore.swift
//  AzanApp
//

import Foundation

@MainActor
class LocationStore: ObservableObject {
    @Published var location: SavedLocation {
        didSet {
            save()
        }
    }
    
    private let key = "savedLocation"
    
    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode(SavedLocation.self, from: data) {
            location = decoded
        } else {
            location = .defaultLocation
        }
    }
    
    private func save() {
        if let data = try? JSONEncoder().encode(location) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

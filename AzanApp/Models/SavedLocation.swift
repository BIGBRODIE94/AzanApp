//
//  SavedLocation.swift
//  AzanApp
//

import Foundation

struct SavedLocation: Codable, Equatable {
    var city: String
    var country: String
    var latitude: Double
    var longitude: Double
    var timeZoneIdentifier: String
    
    var displayName: String {
        "\(city), \(country)"
    }
    
    var coordinatesDisplay: String {
        let latDir = latitude >= 0 ? "N" : "S"
        let lonDir = longitude >= 0 ? "E" : "W"
        return String(format: "%.2f°%@, %.2f°%@", abs(latitude), latDir, abs(longitude), lonDir)
    }
    
    static let defaultLocation = SavedLocation(
        city: "Herndon",
        country: "United States",
        latitude: 38.9696,
        longitude: -77.3861,
        timeZoneIdentifier: "America/New_York"
    )
}

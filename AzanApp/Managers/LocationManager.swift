//
//  LocationManager.swift
//  AzanApp
//

import Foundation
import CoreLocation
import Combine

@MainActor
class LocationManager: NSObject, ObservableObject {
    @Published var currentLocation: CLLocation?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var isSearching = false
    @Published var searchError: String?
    
    private let geocoder = CLGeocoder()
    private let locationManager = CLLocationManager()
    
    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyKilometer
        authorizationStatus = locationManager.authorizationStatus
    }
    
    func requestLocation() {
        locationManager.requestWhenInUseAuthorization()
        locationManager.requestLocation()
    }
    
    func searchCity(_ query: String) async -> [SavedLocation]? {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard trimmed.count >= 2 else { return nil }
        isSearching = true
        searchError = nil
        defer { isSearching = false }
        
        // 1. Try coordinates first (e.g. "38.97, -77.39" or "38.97 -77.39")
        if let coords = parseCoordinates(trimmed) {
            return await reverseGeocode(location: coords).map { [$0] }
        }
        
        // 2. Build queries to try (zip codes, city names, full addresses)
        let queries = buildSearchQueries(trimmed)
        
        for searchQuery in queries {
            do {
                let placemarks: [CLPlacemark] = try await withCheckedThrowingContinuation { continuation in
                    geocoder.geocodeAddressString(searchQuery) { placemarks, error in
                        if let error = error {
                            continuation.resume(throwing: error)
                        } else {
                            continuation.resume(returning: placemarks ?? [])
                        }
                    }
                }
                let results = placemarks.compactMap { pm -> SavedLocation? in
                    guard let loc = pm.location else { return nil }
                    let tz = pm.timeZone ?? TimeZone(identifier: "UTC") ?? TimeZone.current
                    let city = pm.locality ?? pm.subLocality ?? pm.administrativeArea ?? pm.subAdministrativeArea ?? pm.postalCode ?? pm.country ?? "Unknown"
                    let country = pm.country ?? "Unknown"
                    return SavedLocation(
                        city: city,
                        country: country,
                        latitude: loc.coordinate.latitude,
                        longitude: loc.coordinate.longitude,
                        timeZoneIdentifier: tz.identifier
                    )
                }
                if !results.isEmpty {
                    return results
                }
            } catch {
                searchError = error.localizedDescription
                continue
            }
        }
        return nil
    }
    
    /// Parse "lat, lon" or "lat lon" into CLLocation
    private func parseCoordinates(_ input: String) -> CLLocation? {
        let parts = input.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .compactMap { Double($0) }
        if parts.count == 2 {
            let lat = parts[0]
            let lon = parts[1]
            if lat >= -90, lat <= 90, lon >= -180, lon <= 180 {
                return CLLocation(latitude: lat, longitude: lon)
            }
        }
        let spaceParts = input.split(separator: " ")
            .compactMap { Double($0) }
        if spaceParts.count == 2 {
            let lat = spaceParts[0]
            let lon = spaceParts[1]
            if lat >= -90, lat <= 90, lon >= -180, lon <= 180 {
                return CLLocation(latitude: lat, longitude: lon)
            }
        }
        return nil
    }
    
    private func buildSearchQueries(_ input: String) -> [String] {
        var queries = [input]
        let trimmed = input.trimmingCharacters(in: .whitespaces)
        
        // US ZIP code: 5 digits (12345) or 5+4 (12345-6789)
        let digitsOnly = trimmed.filter { $0.isNumber }
        if digitsOnly.count == 5 {
            if !trimmed.uppercased().contains("USA") && !trimmed.uppercased().contains("UNITED STATES") {
                queries.append(contentsOf: ["\(trimmed), USA", "\(trimmed), United States"])
            }
        } else if digitsOnly.count == 9 && (trimmed.contains("-") || trimmed.count == 9) {
            let formatted = trimmed.contains("-") ? trimmed : "\(trimmed.prefix(5))-\(trimmed.suffix(4))"
            if !trimmed.uppercased().contains("USA") {
                queries.append(contentsOf: ["\(formatted), USA", "\(formatted), United States"])
            }
        }
        
        // Canadian postal code: A1A 1A1 or A1A1A1
        let canadianPattern = #"^[A-Za-z][0-9][A-Za-z]\s*[0-9][A-Za-z][0-9]$"#
        if trimmed.range(of: canadianPattern, options: .regularExpression) != nil {
            let lettersDigits = String(trimmed.filter { $0.isLetter || $0.isNumber }).uppercased()
            let withSpace = lettersDigits.count == 6
                ? "\(lettersDigits.prefix(3)) \(lettersDigits.suffix(3))"
                : trimmed.uppercased()
            if !trimmed.uppercased().contains("CANADA") && !trimmed.uppercased().contains(", CA") {
                queries.append(contentsOf: ["\(withSpace), Canada", "\(withSpace), CA"])
            }
        }
        
        // UK postcode pattern
        if trimmed.range(of: #"^[A-Za-z]{1,2}[0-9][0-9A-Za-z]?\s*[0-9][A-Za-z]{2}$"#, options: .regularExpression) != nil {
            if !trimmed.uppercased().contains("UK") && !trimmed.uppercased().contains("UNITED KINGDOM") {
                queries.append("\(trimmed), United Kingdom")
            }
        }
        
        return queries
    }
    
    func reverseGeocode(location: CLLocation) async -> SavedLocation? {
        do {
            let placemarks: [CLPlacemark] = try await withCheckedThrowingContinuation { continuation in
                geocoder.reverseGeocodeLocation(location) { placemarks, error in
                    if let error = error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume(returning: placemarks ?? [])
                    }
                }
            }
            guard let pm = placemarks.first,
                  let tz = pm.timeZone else { return nil }
            let city = pm.locality ?? pm.administrativeArea ?? pm.country ?? "Current Location"
            let country = pm.country ?? "Unknown"
            return SavedLocation(
                city: city,
                country: country,
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude,
                timeZoneIdentifier: tz.identifier
            )
        } catch {
            return nil
        }
    }
}

extension LocationManager: CLLocationManagerDelegate {
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        Task { @MainActor in
            currentLocation = locations.last
        }
    }
    
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            searchError = error.localizedDescription
        }
    }
    
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            authorizationStatus = manager.authorizationStatus
        }
    }
}

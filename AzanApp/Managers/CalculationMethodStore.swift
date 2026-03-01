//
//  CalculationMethodStore.swift
//  AzanApp
//

import Foundation
import Adhan

struct CalculationMethodOption: Identifiable {
    let id: String
    let name: String
    let region: String
    let method: CalculationMethod
    
    static let options: [CalculationMethodOption] = [
        .init(id: "northAmerica", name: "ISNA (North America)", region: "USA, Canada", method: .northAmerica),
        .init(id: "moonsightingCommittee", name: "Moonsighting Committee", region: "North America, UK", method: .moonsightingCommittee),
        .init(id: "muslimWorldLeague", name: "Muslim World League", region: "Europe, Far East", method: .muslimWorldLeague),
        .init(id: "egyptian", name: "Egyptian", region: "Africa, Syria, Iraq", method: .egyptian),
        .init(id: "karachi", name: "University of Islamic Sciences, Karachi", region: "Pakistan, Bangladesh, India", method: .karachi),
        .init(id: "ummAlQura", name: "Umm al-Qura", region: "Saudi Arabia", method: .ummAlQura),
        .init(id: "dubai", name: "Dubai", region: "UAE", method: .dubai),
        .init(id: "singapore", name: "Singapore", region: "Singapore, Malaysia, Indonesia", method: .singapore),
        .init(id: "tehran", name: "Tehran", region: "Iran", method: .tehran),
        .init(id: "turkey", name: "Turkey", region: "Turkey", method: .turkey)
    ]
}

@MainActor
class CalculationMethodStore: ObservableObject {
    @Published var selectedId: String {
        didSet {
            UserDefaults.standard.set(selectedId, forKey: "calculationMethod")
        }
    }
    
    var calculationParameters: CalculationParameters {
        (CalculationMethodOption.options.first { $0.id == selectedId } ?? .options[0]).method.params
    }
    
    init() {
        selectedId = UserDefaults.standard.string(forKey: "calculationMethod") ?? "northAmerica"
    }
}

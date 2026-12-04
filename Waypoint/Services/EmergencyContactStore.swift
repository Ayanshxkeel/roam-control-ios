import Foundation
import Combine

struct EmergencyContact: Codable, Equatable {
    let name: String
    let phone: String

    static func make(name: String, phone: String) -> EmergencyContact? {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let input = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        let allowed = CharacterSet(charactersIn: "+0123456789 ()-.\t\n\r")
        guard !name.isEmpty, name.count <= 100, input.count <= 60,
              input.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return nil }
        let digits = input.filter { $0.isASCII && $0.isNumber }
        guard (7...15).contains(digits.count), input.filter({ $0 == "+" }).count <= 1,
              !input.contains("+") || input.hasPrefix("+") else { return nil }
        return EmergencyContact(name: name, phone: (input.hasPrefix("+") ? "+" : "") + digits)
    }
    var isValid: Bool { Self.make(name: name, phone: phone) != nil }
}

/// Each account sets up its own contact on each iPhone. Contacts are never sent to the owner.
@MainActor final class EmergencyContactStore: ObservableObject {
    @Published private(set) var contact: EmergencyContact?
    @Published private(set) var accountID: UUID?
    @Published var impactAlertsEnabled = false {
        didSet {
            if let id = accountID { defaults.set(impactAlertsEnabled, forKey: "emergency.impact.v1.\(id.uuidString)") }
        }
    }
    private let defaults: UserDefaults
    init(defaults: UserDefaults = .standard) { self.defaults = defaults }
    private func key(_ id: UUID) -> String { "emergency.contact.v2.\(id.uuidString)" }
    func bind(to id: UUID?) {
        guard accountID != id else { return }
        accountID = nil; impactAlertsEnabled = false; contact = nil
        accountID = id
        if let id { impactAlertsEnabled = defaults.bool(forKey: "emergency.impact.v1.\(id.uuidString)") }
        guard let id, let data = defaults.data(forKey: key(id)),
              let saved = try? JSONDecoder().decode(EmergencyContact.self, from: data), saved.isValid else { return }
        contact = EmergencyContact.make(name: saved.name, phone: saved.phone)
    }
    func isReady(for id: UUID?) -> Bool { id != nil && accountID == id && contact?.isValid == true }
    @discardableResult func save(name: String, phone: String) -> Bool {
        guard let id = accountID, let saved = EmergencyContact.make(name: name, phone: phone),
              let data = try? JSONEncoder().encode(saved) else { return false }
        defaults.set(data, forKey: key(id)); contact = saved
        return true
    }
}

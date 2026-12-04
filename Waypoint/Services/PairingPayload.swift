import Foundation

enum PairingPayload {
    static func normalizedXML(_ data: Data) throws -> Data {
        guard isValid(data) else { throw CocoaError(.fileReadCorruptFile) }
        let value = try PropertyListSerialization.propertyList(from: data, options: [], format: nil)
        let xml = try PropertyListSerialization.data(fromPropertyList: value, format: .xml, options: 0)
        guard xml.count <= 2_000_000 else { throw CocoaError(.fileReadTooLarge) }
        return xml
    }

    static func isValid(_ data: Data) -> Bool {
        guard !data.isEmpty, data.count <= 2_000_000,
              let value = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil),
              let record = value as? [String: Any], !record.isEmpty else { return false }
        // The device library validates the actual pairing fields and device identity.
        return true
    }
}

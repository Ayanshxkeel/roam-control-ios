import Foundation

/// Only the virtual device pair is routable. No forwarding, external socket or DNS.
enum LocalPacket {
    private static let local: [UInt8] = [10, 7, 1, 1]
    private static let peer: [UInt8] = [10, 7, 0, 1]
    static let interfaceAddress = local.map(String.init).joined(separator: ".")
    static let peerAddress = peer.map(String.init).joined(separator: ".")
    static let singleHostMask = "255.255.255.255"

    static func reply(to packet: Data) -> Data? {
        guard packet.count >= 20 else { return nil }
        let valid = packet.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) -> Bool in
            let headerSize = Int(bytes[0] & 15) * 4
            let declaredLength = Int(bytes[2]) * 256 + Int(bytes[3])
            return bytes[0] >> 4 == 4 && headerSize >= 20 && headerSize <= packet.count &&
                declaredLength == packet.count &&
                bytes[12..<16].elementsEqual(local) && bytes[16..<20].elementsEqual(peer)
        }
        guard valid else { return nil }

        // Both IP and transport checksums sum these same words, regardless of their order.
        // TCP/UDP ports must remain intact for the local network stack to deliver both directions.
        var inbound = packet
        inbound.withUnsafeMutableBytes { (bytes: UnsafeMutableRawBufferPointer) in
            for i in 0..<4 { bytes.swapAt(12 + i, 16 + i) }
        }
        return inbound
    }
}

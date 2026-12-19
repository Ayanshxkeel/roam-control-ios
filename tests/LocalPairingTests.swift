import Darwin
import Foundation

@main struct LocalPairingTests {
    static func main() {
        for number in [-1, 0, 80, 49151, 65536] {
            precondition(LocalPairingEndpoint.valid(number) == nil)
        }
        for number in [49152, 49217, 65535] {
            precondition(LocalPairingEndpoint.valid(number) == UInt16(number))
        }
        var value = sockaddr_in()
        value.sin_len = UInt8(MemoryLayout<sockaddr_in>.stride)
        value.sin_family = sa_family_t(AF_INET)
        value.sin_addr.s_addr = inet_addr("192.0.2.50")
        let data = withUnsafeBytes(of: &value) { Data($0) }
        precondition(LocalPairingEndpoint.matchesThisPhone(data, addresses: ["192.0.2.50"]))
        precondition(!LocalPairingEndpoint.matchesThisPhone(data, addresses: ["192.0.2.51"]))
        for corrupt in [Data(), data.prefix(3), data.dropLast(), Data(repeating: 0, count: 513)] {
            precondition(!LocalPairingEndpoint.matchesThisPhone(corrupt, addresses: ["192.0.2.50"]))
        }
        print("PASS: valid pairing ports, local interface matching and malformed announcements")
    }
}

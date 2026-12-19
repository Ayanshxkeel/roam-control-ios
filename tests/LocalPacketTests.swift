import Foundation

@main struct LocalPacketTests {
    /// IPv4 and transport pseudoheaders both include the source and destination as 16-bit words.
    private static func sum(_ bytes: Data) -> Int {
        let octets = Array(bytes)
        precondition(octets.count % 2 == 0)
        var value = 0
        for i in stride(from: 0, to: octets.count, by: 2) {
            value += Int(octets[i]) * 256 + Int(octets[i+1])
        }
        return value
    }

    static func main() {
        precondition(LocalPacket.interfaceAddress == "10.7.1.1")
        precondition(LocalPacket.peerAddress == "10.7.0.1")
        precondition(LocalPacket.singleHostMask == "255.255.255.255")
        let original = Data([
            0x45, 0, 0, 30, 0x12, 0x34, 0x40, 0, 64, 17, 0x88, 0x92,
            10, 7, 1, 1, 10, 7, 0, 1,
            0x12, 0x34, 0xc0, 0, 0, 10, 0, 0, 0xab, 0xcd
        ])
        let reply = LocalPacket.reply(to: original)!
        precondition(reply.count == original.count)
        precondition(reply.prefix(12) == original.prefix(12))
        precondition(reply[12..<16] == original[16..<20])
        precondition(reply[16..<20] == original[12..<16])
        precondition(reply.dropFirst(20) == original.dropFirst(20))
        precondition(sum(reply.prefix(20)) == sum(original.prefix(20)))
        precondition(sum(reply.dropFirst(12)) == sum(original.dropFirst(12)))
        precondition(LocalPacket.reply(to: reply) == nil)
        let slice = (Data([0, 1, 2]) + original).dropFirst(3)
        precondition(LocalPacket.reply(to: slice) == reply)

        for length in 0..<original.count {
            precondition(LocalPacket.reply(to: original.prefix(length)) == nil)
        }
        for (index, badByte): (Int, UInt8) in [
            (0, 0x65), (0, 0x44), (0, 0x4f), (2, 1), (3, 29),
            (12, 192), (14, 2), (16, 127), (18, 1), (19, 2)
        ] {
            var malformed = original
            malformed[index] = badByte
            precondition(LocalPacket.reply(to: malformed) == nil)
        }

        var withOptions = original
        withOptions.insert(contentsOf: [1, 1, 1, 0], at: 20)
        withOptions[0] = 0x46
        withOptions[3] = 34
        precondition(LocalPacket.reply(to: withOptions)?.dropFirst(20) == withOptions.dropFirst(20))
        print("Local packet routing tests passed")
    }
}

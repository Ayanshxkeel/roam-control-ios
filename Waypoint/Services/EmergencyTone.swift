import Foundation

enum EmergencyTone {
    static let duration = 10
    static func wave() -> Data {
        let rate = 22050, count = rate * duration
        var data = Data()
        func text(_ value: String) { data.append(contentsOf: value.utf8) }
        func word<T: FixedWidthInteger>(_ value: T) { var v = value.littleEndian; withUnsafeBytes(of: &v) { data.append(contentsOf: $0) } }
        text("RIFF"); word(UInt32(36 + count * 2)); text("WAVEfmt "); word(UInt32(16))
        word(UInt16(1)); word(UInt16(1)); word(UInt32(rate)); word(UInt32(rate * 2)); word(UInt16(2)); word(UInt16(16))
        text("data"); word(UInt32(count * 2))
        var phase = 0.0
        for i in 0..<count {
            let t = Double(i) / Double(rate)
            let frequency = 700 + 350 * (0.5 + 0.5 * sin(t * .pi * 4))
            phase += 2 * .pi * frequency / Double(rate)
            let beat = t.truncatingRemainder(dividingBy: 0.5)
            let envelope = max(0, min(1, beat * 80, (0.32 - beat) * 80, (Double(duration) - t) * 40))
            word(Int16(sin(phase) * 16000 * envelope))
        }
        return data
    }
}

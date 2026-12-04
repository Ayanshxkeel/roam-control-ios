import Foundation
@main struct EmergencyToneTests {
 static func main() throws {
  let wave = EmergencyTone.wave()
  func value(_ offset: Int, _ bytes: Int) -> Int { (0..<bytes).reduce(0) { $0 | Int(wave[offset+$1]) << ($1*8) } }
  assert(String(data: wave[0..<4], encoding: .utf8) == "RIFF")
  assert(String(data: wave[8..<12], encoding: .utf8) == "WAVE")
  assert(value(4,4) == wave.count-8)
  assert(value(20,2) == 1 && value(22,2) == 1 && value(34,2) == 16)
  let rate = value(24,4), bytes = value(40,4)
  assert(rate == 22050 && bytes == wave.count-44 && bytes/(rate*2) == 10)
  var peak = 0
  for i in stride(from: 44, to: wave.count, by: 2) {
   peak = max(peak, abs(Int(Int16(bitPattern: UInt16(value(i,2))))))
  }
  assert(peak > 10000 && peak < 32767)
  for second in 0..<EmergencyTone.duration {
   let silentOffset = 44 + Int((Double(second) + 0.4) * Double(rate)) * 2
   assert(value(silentOffset,2) == 0, "Each beep must have a silent interval")
  }
  print("PASS: valid ten-second PCM alert, consistent headers, non-silent and unclipped samples")
 }
}

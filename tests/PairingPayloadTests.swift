import Foundation
@main struct PairingPayloadTests {
 static func main() throws {
  for data in [Data(), Data("not a pairing file".utf8), Data("<html>error</html>".utf8), Data("{}".utf8), Data(repeating: 0, count: 2_000_001)] {
   assert(!PairingPayload.isValid(data))
  }
  for format in [PropertyListSerialization.PropertyListFormat.xml, .binary] {
   let document = try PropertyListSerialization.data(fromPropertyList: ["test_record": "synthetic"], format: format, options: 0)
   assert(PairingPayload.isValid(document))
   let normalized = try PairingPayload.normalizedXML(document)
   assert(String(data: normalized, encoding: .utf8)?.contains("<?xml") == true)
   let decoded = try PropertyListSerialization.propertyList(from: normalized, options: [], format: nil) as! [String: String]
   assert(decoded["test_record"] == "synthetic")
   let array = try PropertyListSerialization.data(fromPropertyList: ["not a dictionary"], format: format, options: 0)
   assert(!PairingPayload.isValid(array))
  }
  let largeBinary = try PropertyListSerialization.data(fromPropertyList: ["Certificate": Data(repeating: 42, count: 1_600_000)], format: .binary, options: 0)
  assert(PairingPayload.isValid(largeBinary))
  do {
   _ = try PairingPayload.normalizedXML(largeBinary)
   assertionFailure("Expanded XML over 2 MB must be rejected before replacing the saved record")
  } catch { }
  let unicode = try PropertyListSerialization.data(fromPropertyList: ["DeviceName": "Téléphone 📱", "Certificate": Data([0, 128, 255])], format: .binary, options: 0)
  let converted = try PairingPayload.normalizedXML(unicode)
  let roundTrip = try PropertyListSerialization.propertyList(from: converted, options: [], format: nil) as! [String: Any]
  assert(roundTrip["DeviceName"] as? String == "Téléphone 📱")
  assert(roundTrip["Certificate"] as? Data == Data([0, 128, 255]))
  print("PASS: XML/binary dictionaries accepted; empty, corrupt, wrong-type and oversized pairing payloads rejected")
 }
}

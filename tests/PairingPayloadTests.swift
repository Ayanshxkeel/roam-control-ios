import Foundation
@main struct PairingPayloadTests {
 static func main() throws {
  for data in [Data(), Data("not a pairing file".utf8), Data("<html>error</html>".utf8), Data("{}".utf8), Data(repeating: 0, count: 2_000_001)] {
   assert(!PairingPayload.isValid(data))
  }
  for format in [PropertyListSerialization.PropertyListFormat.xml, .binary] {
   let document = try PropertyListSerialization.data(fromPropertyList: ["test_record": "synthetic"], format: format, options: 0)
   assert(PairingPayload.isValid(document))
   let array = try PropertyListSerialization.data(fromPropertyList: ["not a dictionary"], format: format, options: 0)
   assert(!PairingPayload.isValid(array))
  }
  print("PASS: XML/binary dictionaries accepted; empty, corrupt, wrong-type and oversized pairing payloads rejected")
 }
}

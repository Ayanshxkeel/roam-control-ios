import Foundation
@main struct EmergencyContactTests {
 @MainActor static func main() {
  let valid = EmergencyContact.make(name: "  Contact  ", phone: "+1 (416) 555-0123")!
  assert(valid.name == "Contact" && valid.phone == "+14165550123")
  for phone in ["911", "+12ABC3456789", "123+4567890", "++14165550123", "١٤١٦٥٥٥٠١٢٣", "1234567890123456", "1234567;123"] {
   assert(EmergencyContact.make(name: "Contact", phone: phone) == nil)
  }
  assert(EmergencyContact.make(name: "   ", phone: valid.phone) == nil)
  let suite = "RoamContactTests.\(UUID().uuidString)"
  let defaults = UserDefaults(suiteName: suite)!
  defer { defaults.removePersistentDomain(forName: suite) }
  let store = EmergencyContactStore(defaults: defaults)
  let a = UUID(), b = UUID()
  assert(!store.save(name: valid.name, phone: valid.phone))
  store.bind(to: a); assert(!store.isReady(for: a))
  assert(store.save(name: valid.name, phone: valid.phone))
  assert(store.isReady(for: a) && !store.isReady(for: b))
  assert(!store.save(name: "", phone: "bad") && store.contact == valid)
  store.impactAlertsEnabled = true
  store.bind(to: b); assert(store.contact == nil && !store.isReady(for: b) && !store.impactAlertsEnabled)
  store.bind(to: nil); assert(store.contact == nil && !store.impactAlertsEnabled)
  let restored = EmergencyContactStore(defaults: defaults)
  restored.bind(to: a); assert(restored.contact == valid && restored.isReady(for: a) && restored.impactAlertsEnabled)
  let countdown = EmergencyCountdown(now: 100)
  assert(countdown.remaining(at: 100) == 10)
  assert(countdown.remaining(at: 100.9) == 10)
  assert(countdown.remaining(at: 101) == 9)
  assert(countdown.remaining(at: 109.9) == 1)
  assert(countdown.remaining(at: 110) == 0)
  assert(countdown.remaining(at: 150) == 0)
  assert(countdown.remaining(at: 99) == 10)
  assert(countdown.remaining(at: .greatestFiniteMagnitude) == 0)
  assert(countdown.remaining(at: .nan) == 10)
  print("PASS: contact validation, account isolation, persistence, invalid edit preservation and monotonic 10-second countdown")
 }
}

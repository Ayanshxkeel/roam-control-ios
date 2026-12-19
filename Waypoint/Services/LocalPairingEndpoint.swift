import Darwin
import Foundation

enum LocalPairingEndpoint {
    static let standard: UInt16 = 49152
    static let overrideKey = "roam.pairingPort"
    static func valid(_ number: Int) -> UInt16? {
        (Int(standard)...65535).contains(number) ? UInt16(number) : nil
    }

    static func addresses() -> [(name: String, ip: String)] {
        var first: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&first) == 0, let first else { return [] }
        defer { freeifaddrs(first) }
        var entries: [(String, String)] = []
        var node: UnsafeMutablePointer<ifaddrs>? = first
        while let current = node {
            let entry = current.pointee
            node = entry.ifa_next
            guard entry.ifa_flags & UInt32(IFF_UP) != 0, let address = entry.ifa_addr,
                  let ip = numeric(address) else { continue }
            entries.append((String(cString: entry.ifa_name), ip))
        }
        return entries
    }

    static var hasLocalLink: Bool {
        addresses().contains { $0.name.hasPrefix("utun") && $0.ip == "10.7.1.1" }
    }

    static func numeric(_ address: UnsafePointer<sockaddr>) -> String? {
        guard [AF_INET, AF_INET6].contains(Int32(address.pointee.sa_family)) else { return nil }
        var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
        guard getnameinfo(address, socklen_t(address.pointee.sa_len), &host,
                          socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0 else { return nil }
        return String(cString: host)
    }

    static func matchesThisPhone(_ data: Data, addresses: Set<String>) -> Bool {
        var storage = sockaddr_storage()
        guard data.count >= 2, data.count <= MemoryLayout.size(ofValue: storage) else { return false }
        _ = withUnsafeMutableBytes(of: &storage) { data.copyBytes(to: $0) }
        guard Int(storage.ss_len) == data.count else { return false }
        return withUnsafePointer(to: &storage) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                guard let ip = numeric($0) else { return false }
                return addresses.contains(ip)
            }
        }
    }
}

/// Only use a port announced by one of this phone's own interfaces. Never dial a Bonjour host.
@MainActor final class PairingPortLookup: NSObject, @preconcurrency NetServiceBrowserDelegate, @preconcurrency NetServiceDelegate {
    private let browser = NetServiceBrowser()
    private var pending: [NetService] = []
    private var port: UInt16?
    private let local = Set(LocalPairingEndpoint.addresses().map(\.ip))

    func resolve() async throws -> UInt16 {
        if let manual = LocalPairingEndpoint.valid(UserDefaults.standard.integer(forKey: LocalPairingEndpoint.overrideKey)) {
            return manual
        }
        browser.delegate = self
        browser.searchForServices(ofType: "_remotepairing._tcp.", inDomain: "local.")
        defer {
            browser.stop()
            browser.delegate = nil
            for service in pending { service.delegate = nil; service.stop() }
        }
        for _ in 0..<15 {
            try await Task.sleep(for: .milliseconds(100))
            if let port { return port }
        }
        return LocalPairingEndpoint.standard
    }

    func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {
        guard pending.count < 24 else { return }
        pending.append(service)
        service.delegate = self
        service.resolve(withTimeout: 1.4)
    }

    func netServiceDidResolveAddress(_ sender: NetService) {
        guard let candidate = LocalPairingEndpoint.valid(sender.port),
              sender.addresses?.contains(where: { LocalPairingEndpoint.matchesThisPhone($0, addresses: local) }) == true else { return }
        port = candidate
    }
}

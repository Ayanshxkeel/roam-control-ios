import NetworkExtension

final class LocalPacketProvider: NEPacketTunnelProvider {
    private let queue = DispatchQueue(label: "roam.local-tunnel.flow")
    private var runningID: UUID?

    override func startTunnel(options: [String: NSObject]?, completionHandler: @escaping (Error?) -> Void) {
        let configuration = NEPacketTunnelNetworkSettings(tunnelRemoteAddress: LocalPacket.peerAddress)
        let ipv4 = NEIPv4Settings(addresses: [LocalPacket.interfaceAddress], subnetMasks: [LocalPacket.singleHostMask])
        ipv4.includedRoutes = [
            NEIPv4Route(destinationAddress: LocalPacket.peerAddress, subnetMask: LocalPacket.singleHostMask)
        ]
        ipv4.excludedRoutes = [.default()]
        configuration.ipv4Settings = ipv4

        queue.async {
            let id = UUID()
            self.runningID = id
            self.setTunnelNetworkSettings(configuration) { error in
                self.queue.async {
                    guard id == self.runningID else {
                        completionHandler(CancellationError())
                        return
                    }
                    if let error {
                        self.runningID = nil
                        completionHandler(error)
                        return
                    }
                    self.receive(id)
                    completionHandler(nil)
                }
            }
        }
    }

    override func stopTunnel(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        queue.async {
            self.runningID = nil
            completionHandler()
        }
    }

    private func receive(_ id: UUID) {
        packetFlow.readPacketObjects { [weak self] packets in
            guard let self else { return }
            self.queue.async {
                guard self.runningID == id else { return }
                let inbound = packets.compactMap { packet -> NEPacket? in
                    guard packet.protocolFamily == sa_family_t(AF_INET),
                          let reply = LocalPacket.reply(to: packet.data) else { return nil }
                    return NEPacket(data: reply, protocolFamily: packet.protocolFamily)
                }
                if !inbound.isEmpty && !self.packetFlow.writePacketObjects(inbound) {
                    self.runningID = nil
                    self.cancelTunnelWithError(NSError(
                        domain: "RoamLocalTunnel", code: 1,
                        userInfo: [NSLocalizedDescriptionKey: "The local connection stopped accepting packets. Reconnect to try again."]
                    ))
                    return
                }
                self.receive(id)
            }
        }
    }
}

import Foundation
import Network
import CryptoKit
import Security

struct LinkSnapshot: Codable {
    let rooms: [Room]
    let sensors: [Sensor]
    let updated: Date
    var nextPoll: Date?
    var revision: Date?
    var inventory: [TuyaDevice]?
}

private struct LinkMessage: Codable {
    let id: String
    let name: String
    let healthy: Bool
    let preferred: Bool?
    let snapshot: LinkSnapshot?
    let request: LinkCursor?
    let batch: LinkBatch?
}

@MainActor
final class BuhoLink: ObservableObject {
    static let service = "_buho-link._tcp"
    @Published private(set) var peers: [String: String] = [:]
    @Published private(set) var leader: String
    @Published private(set) var failure: String?
    @Published private(set) var enabled = false
    @Published private(set) var syncing = false
    let id: String
    @Published private(set) var preferred: Bool
    @Published private(set) var legacyPeer = false
    private var retryPreferredAt: Date?
    func preferThisMac(_ value: Bool) {
        preferred = value
        UserDefaults.standard.set(value, forKey: "preferredMac")
        elect()
        for channel in channels.values where channel.ready { send(channel) }
    }
    var direct: Bool { leader == id }
    var onRoleChange: (() -> Void)?
    var onSnapshot: ((LinkSnapshot) -> Void)?
    var local: LinkSnapshot?
    var healthy = true {
        didSet {
            retryPreferredAt = healthy ? nil : Date().addingTimeInterval(300)
            elect()
        }
    }
    private let history: History
    private var browser: NWBrowser?
    private var listener: NWListener?
    private var endpoints: [String: NWEndpoint] = [:]
    private var channels: [ObjectIdentifier: Channel] = [:]
    private var timer: Task<Void, Never>?
    private var parameters: NWParameters?
    private var retryAfter: [String: Date] = [:]
    private var lastSource: String?
    private var lastUpdate: Date?

    @MainActor private final class Channel {
        let wire: NWConnection
        let target: String?
        var message: LinkMessage?
        var seen = Date()
        var sent = Date.distantPast
        var sending = false
        var ready = false
        init(_ wire: NWConnection, target: String?) { self.wire = wire; self.target = target }
    }

    init(history: History, preferred: Bool = false) {
        self.preferred = preferred
        self.history = history
        id = history.linkIdentity()
        leader = id
    }

    static func network(_ keys: Keys) -> NWParameters {
        let tls = NWProtocolTLS.Options()
        let options = tls.securityProtocolOptions
        let secret = HKDF<SHA256>.deriveKey(inputKeyMaterial: SymmetricKey(data: Data(keys.apiSecret.utf8)),
            salt: Data(keys.apiKey.utf8), info: Data("Buho Link 1 / \(keys.apiRegion ?? "eu")".utf8), outputByteCount: 32)
        let key = secret.withUnsafeBytes { DispatchData(bytes: $0) }
        let identity = Data("BuhoLink1".utf8).withUnsafeBytes { DispatchData(bytes: $0) }
        sec_protocol_options_add_pre_shared_key(options, key as __DispatchData, identity as __DispatchData)
        sec_protocol_options_set_min_tls_protocol_version(options, .TLSv12)
        sec_protocol_options_set_max_tls_protocol_version(options, .TLSv12)
        sec_protocol_options_append_tls_ciphersuite(options, tls_ciphersuite_t(rawValue: 0x00A8)!)
        let params = NWParameters(tls: tls, tcp: NWProtocolTCP.Options())
        params.prohibitedInterfaceTypes = [.cellular, .other]
        return params
    }

    func configure(_ keys: Keys?) {
        timer?.cancel()
        browser?.cancel()
        listener?.cancel()
        for channel in channels.values { channel.wire.cancel() }
        channels.removeAll()
        endpoints.removeAll()
        retryAfter.removeAll()
        parameters = nil
        enabled = keys != nil
        failure = nil
        elect()
        guard let keys else { return }
        let params = Self.network(keys)
        parameters = params
        do {
            let server = try NWListener(using: params)
            listener = server
            server.service = .init(name: id, type: Self.service)
            server.newConnectionHandler = { [weak self, weak server] wire in
                MainActor.assumeIsolated {
                    guard let self, server === self.listener, self.enabled else { wire.cancel(); return }
                    self.attach(wire, target: nil)
                }
            }
            server.stateUpdateHandler = { [weak self, weak server] state in
                MainActor.assumeIsolated {
                    guard let self, server === self.listener else { return }
                    if case .failed(let error) = state { self.failure = error.localizedDescription }
                }
            }
            server.start(queue: .main)
            let scan = NWBrowser(for: .bonjour(type: Self.service, domain: "local."), using: .tcp)
            browser = scan
            scan.stateUpdateHandler = { [weak self, weak scan] state in
                MainActor.assumeIsolated {
                    guard let self, self.browser === scan else { return }
                    switch state {
                    case .failed(let error), .waiting(let error): self.failure = error.localizedDescription
                    case .ready: self.failure = nil
                    default: break
                    }
                }
            }
            scan.browseResultsChangedHandler = { [weak self, weak scan] results, _ in
                MainActor.assumeIsolated {
                    guard let self, self.browser === scan else { return }
                    self.endpoints.removeAll()
                    for result in results {
                        if case .service(let name, _, _, _) = result.endpoint,
                           UUID(uuidString: name) != nil, name > self.id { self.endpoints[name] = result.endpoint }
                    }
                    self.tick()
                }
            }
            scan.start(queue: .main)
            timer = Task { [weak self] in
                while !Task.isCancelled {
                    self?.tick()
                    try? await Task.sleep(for: .seconds(1))
                }
            }
        } catch { failure = error.localizedDescription }
    }

    private func tick() {
        guard let parameters else { return }
        if preferred && !direct, let retryPreferredAt, Date() >= retryPreferredAt {
            healthy = true
        }
        for ch in Array(channels.values) {
            if Date().timeIntervalSince(ch.seen) > 15 { drop(ch) }
            else if ch.ready && Date().timeIntervalSince(ch.sent) >= 4 { send(ch) }
        }
        for (target, endpoint) in endpoints where !channels.values.contains(where: { $0.target == target }) {
            guard (retryAfter[target] ?? .distantPast) <= Date() else { continue }
            attach(NWConnection(to: endpoint, using: parameters), target: target)
        }
    }

    private func attach(_ wire: NWConnection, target: String?) {
        guard channels.count < 16 else { wire.cancel(); return }
        let ch = Channel(wire, target: target)
        channels[ObjectIdentifier(ch)] = ch
        wire.stateUpdateHandler = { [weak self, weak ch] state in
            MainActor.assumeIsolated {
                guard let self, let ch else { return }
                switch state {
                case .ready:
                    ch.ready = true
                    self.receive(ch, 4)
                    self.send(ch)
                case .failed, .cancelled: self.drop(ch)
                default: break
                }
            }
        }
        wire.start(queue: .main)
    }

    private func drop(_ ch: Channel) {
        if let target = ch.target, ch.message == nil { retryAfter[target] = Date().addingTimeInterval(20) }
        channels.removeValue(forKey: ObjectIdentifier(ch))
        ch.wire.cancel()
        elect()
    }

    static func choose(_ candidates: [String: Bool], preferred: Set<String> = []) -> String? {
        let available = candidates.filter { $0.value }.keys
        return available.filter { preferred.contains($0) }.min() ?? available.min() ?? candidates.keys.min()
    }

    private func elect() {
        var candidates = [id: healthy]
        var names: [String: String] = [:]
        let messages = channels.values.compactMap(\.message)
        for msg in messages { candidates[msg.id] = msg.healthy; names[msg.id] = msg.name }
        if peers != names { peers = names }
        let busy = messages.contains { $0.batch?.more == true }
        if busy != syncing { syncing = busy }
        // Old peers only use the identifier. Keep their ordering during a rolling upgrade.
        let legacy = messages.contains { $0.preferred == nil }
        if legacyPeer != legacy { legacyPeer = legacy }
        var favorites = Set(messages.filter { $0.preferred == true }.map(\.id))
        if preferred { favorites.insert(id) }
        let winner = Self.choose(candidates, preferred: legacy ? [] : favorites) ?? id
        if winner != leader {
            leader = winner
            lastSource = nil
            local = nil
            onRoleChange?()
        }
        guard !direct, let snap = messages.first(where: { $0.id == winner })?.snapshot,
              lastSource != winner || lastUpdate != (snap.revision ?? snap.updated) else { return }
        lastSource = winner
        lastUpdate = snap.revision ?? snap.updated
        onSnapshot?(snap)
    }

    private func send(_ ch: Channel) {
        guard ch.ready, !ch.sending else { return }
        let peer = ch.message
        let snap = direct ? local : channels.values.compactMap(\.message).first { $0.id == leader }?.snapshot
        var batch: LinkBatch?
        if let request = peer?.request, let snap {
            let ids = Set(snap.rooms.map(\.id) + snap.sensors.map(\.id))
            let page = history.page(after: request, devices: ids)
            if page.cursor != request { batch = page }
        }
        let message = LinkMessage(id: id, name: Host.current().localizedName ?? "Mac", healthy: healthy, preferred: preferred,
            snapshot: direct && healthy ? local : nil, request: peer.map { history.checkpoint($0.id) }, batch: batch)
        guard let body = try? JSONEncoder().encode(message), body.count <= 2_000_000 else { drop(ch); return }
        var packet = withUnsafeBytes(of: UInt32(body.count).bigEndian) { Data($0) }
        packet.append(body)
        ch.sent = Date()
        ch.sending = true
        ch.wire.send(content: packet, completion: .contentProcessed { [weak self, weak ch] error in
            MainActor.assumeIsolated {
                guard let self, let ch else { return }
                ch.sending = false
                if error != nil { self.drop(ch) }
            }
        })
    }

    private func receive(_ ch: Channel, _ size: Int) {
        ch.wire.receive(minimumIncompleteLength: size, maximumLength: size) { [weak self, weak ch] data, _, _, _ in
            MainActor.assumeIsolated {
                guard let self, let ch else { return }
                guard let data, data.count == size else { self.drop(ch); return }
                if size == 4 {
                    let count = data.reduce(0) { $0 * 256 + Int($1) }
                    guard (5...2_000_000).contains(count) else { self.drop(ch); return }
                    self.receive(ch, count)
                    return
                }
                guard let msg = try? JSONDecoder().decode(LinkMessage.self, from: data),
                      UUID(uuidString: msg.id) != nil, msg.id != self.id,
                      ch.target.map({ $0 == msg.id }) ?? (msg.id < self.id),
                      ch.message == nil || ch.message?.id == msg.id else { self.drop(ch); return }
                let first = ch.message == nil
                let pending = ch.message?.request != msg.request
                ch.seen = Date()
                ch.message = msg
                if let batch = msg.batch, batch.cursor != self.history.checkpoint(msg.id),
                   !self.history.merge(batch, from: msg.id) {
                    self.failure = L.t("Error de sincronización")
                    self.drop(ch)
                    return
                }
                self.elect()
                if first || pending || msg.batch != nil { self.send(ch) }
                self.receive(ch, 4)
            }
        }
    }
}

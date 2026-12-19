import Foundation
import Security
import Combine

struct MemberProfile: Codable, Identifiable {
    let id: UUID
    let username: String
    let email: String
    let tiktok: String
    let instagram: String
    let is_owner: Bool
    var referral_source: String? = nil
    var referral_handle: String? = nil
    var profile_photo: String? = nil
    var share_location: Bool? = nil
    var community_enabled: Bool? = nil
    var community_blocked: Bool? = nil
    var community_keep_for_owner: Bool? = nil
    var suspended_until: String? = nil
    var app_version: String? = nil
    var app_build: String? = nil
    var app_version_reported_at: String? = nil
    var last_seen: String? = nil
    var is_active: Bool? = nil
    var latitude: Double? = nil
    var longitude: Double? = nil
    var is_spoofing: Bool? = nil
    var location_updated_at: String? = nil
}
struct OwnerMessage: Codable, Identifiable {
    let id: UUID
    let body: String
    let created_at: String
    var subject_user_id: UUID? = nil
    var is_safety_report: Bool? = nil
}
struct SafetyReport: Decodable, Identifiable {
    let id: UUID
    let destination: String
    let kind: String
    let created_at: String
}
struct AccountSession: Codable {
    let access_token: String
    let refresh_token: String
    var cachedProfile: MemberProfile? = nil
    var cachedMessages: [OwnerMessage]? = nil
}

@MainActor final class AccountStore: ObservableObject {
    @Published var locationSharingPaused = false
    @Published var communitySharingPaused = false
    var communityRequested = false
    func openRequestedCommunity() {
        guard communityRequested else { return }
        communityRequested = false
        NotificationCenter.default.post(name: Notification.Name("RoamOpenCommunity"), object: nil)
    }
    @Published var communityMembers: [MemberProfile] = []
    var needsCommunityRetentionConsent: Bool { profile?.is_owner == false && profile?.community_keep_for_owner != true }
    var canUseCommunity: Bool { profile?.is_owner == true || (profile?.community_enabled == true && profile?.community_blocked != true && !communitySharingPaused) }
    var canShareLocation: Bool {
        (profile?.share_location == true && !locationSharingPaused) || (profile?.community_enabled == true && profile?.community_blocked != true && !communitySharingPaused)
    }
    @Published var profile: MemberProfile?
    @Published var members: [MemberProfile] = []
    @Published var messages: [OwnerMessage] = []
    @Published var inboxLoading = false
    @Published var inboxError = ""
    @Published var readMessageIDs: Set<UUID> = []
    @Published var dismissedMessageIDs: Set<UUID> = []
    var unreadMessages: [OwnerMessage] { messages.filter { !readMessageIDs.contains($0.id) } }
    var pendingMessage: OwnerMessage? { unreadMessages.first { !dismissedMessageIDs.contains($0.id) } }
    func dismissMessage(_ id: UUID) { dismissedMessageIDs.insert(id) }
    func dismissPendingAlerts() { dismissedMessageIDs.formUnion(messages.map(\.id)) }
    func loadReadState() {
        guard let id = profile?.id else { return }
        communitySharingPaused = UserDefaults.standard.bool(forKey: "communityPrivacyOff.\(id)")
        locationSharingPaused = UserDefaults.standard.bool(forKey: "locationPrivacyOff.\(id)")
        readMessageIDs = Set((UserDefaults.standard.stringArray(forKey: "readMessages.\(id)") ?? []).compactMap(UUID.init(uuidString:)))
    }
    func markMessagesRead() {
        guard let id = profile?.id else { return }
        readMessageIDs.formUnion(messages.map(\.id))
        UserDefaults.standard.set(readMessageIDs.map(\.uuidString), forKey: "readMessages.\(id)")
    }
    @Published var busy = false
    @Published var authenticating = false
    var authenticationID = UUID()
    @Published var notice = ""
    @Published var checked = false
    var session: AccountSession?
    var refreshing = false
    var profileRevision = 0
    var sessionRevision = UUID()
    @Published var presenceRequestID = UUID()
    @Published var communityLoading = false
    @Published var communityError = ""
    @Published var sharingStatus = "Waiting for a location report"
    var remember = true
    let keychainService: String
    let transport: URLSession
    let endpoint: String?
    init(endpoint: String? = nil, transport: URLSession? = nil, keychainService: String = "com.ayanshxkeel.roamcontrol.accounts") {
        self.keychainService = keychainService
        self.endpoint = endpoint
        self.transport = transport ?? URLSession(configuration: Self.networkConfiguration())
    }
    static func networkConfiguration() -> URLSessionConfiguration {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 20
        config.waitsForConnectivity = false
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        return config
    }
    var base: String { endpoint ??  (Bundle.main.object(forInfoDictionaryKey: "AccountServerURL") as? String ?? "").trimmingCharacters(in: CharacterSet(charactersIn: "/")) }
    var configured: Bool { base.hasPrefix("https://") }
    struct Reply: Decodable {
        var token: String?
        var sent_count: Int?
        var profile: MemberProfile?
        var members: [MemberProfile]?
        var messages: [OwnerMessage]?
        var reports: [SafetyReport]?
    }
    func request(_ action: String, body: [String: Any] = [:], authenticated: Bool = true) async throws -> Reply {
        guard configured, let url = URL(string: base) else { throw failure("Online accounts are awaiting server setup.") }
        let revision = sessionRevision
        if authenticated, session == nil { throw failure("Please sign in.") }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 15
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if authenticated, let session { req.setValue("Bearer " + session.access_token, forHTTPHeaderField: "Authorization") }
        var payload = body
        payload["action"] = action
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)
        let (data, response) = try await transport.data(for: req)
        try Task.checkCancellation()
        guard !authenticated || revision == sessionRevision else { throw CancellationError() }
        guard let response = response as? HTTPURLResponse else { throw failure("Could not reach the account server.") }
        guard (200..<300).contains(response.statusCode) else {
            let error = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
            throw NSError(domain: "AccountHTTP", code: response.statusCode, userInfo: [NSLocalizedDescriptionKey: error?["message"] as? String ?? "Account request failed (\(response.statusCode)).", "AccountServerCode": error?["code"] as? String ?? ""])
        }
        return try JSONDecoder().decode(Reply.self, from: data)
    }
    func failure(_ text: String) -> NSError { NSError(domain: "Account", code: 1, userInfo: [NSLocalizedDescriptionKey: text]) }
    func save() throws {
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: keychainService, kSecAttrAccount as String: "session"]
        guard remember, let session else { SecItemDelete(query as CFDictionary); return }
        let data = try JSONEncoder().encode(session)
        let attributes: [String: Any] = [kSecValueData as String: data, kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly]
        let status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            var item = query
            attributes.forEach { item[$0.key] = $0.value }
            guard SecItemAdd(item as CFDictionary, nil) == errSecSuccess else { throw failure("Could not securely save your login.") }
        } else if status != errSecSuccess { throw failure("Could not securely update your login.") }
    }

    func restore() async {
        defer { checked = true }
        guard session == nil else { return }
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: keychainService, kSecAttrAccount as String: "session", kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess, let data = item as? Data,
              let saved = try? JSONDecoder().decode(AccountSession.self, from: data) else { return }
        sessionRevision = UUID()
        session = saved
        profile = saved.cachedProfile
        messages = saved.cachedMessages ?? []
        loadReadState()
        if profile != nil { checked = true }
        await refresh()
    }
    func authenticate(signUp: Bool, username: String, email: String, password: String, tiktok: String, instagram: String, stay: Bool, ownerPasswords: [String]? = nil, referralSource: String = "", referralHandle: String = "", profilePhoto: String = "", shareLocation: Bool = false) async {
        guard !busy else { return }
        let operation = UUID(); authenticationID = operation
        busy = true; authenticating = true; notice = ""
        defer { if authenticationID == operation { busy = false; authenticating = false } }
        do {
            clearLocalSession()
            remember = stay
            var body: [String: Any] = ["email": email.trimmingCharacters(in: .whitespacesAndNewlines), "password": password, "username": username, "tiktok": tiktok, "instagram": instagram]
            body["referral_source"] = referralSource
            body["referral_handle"] = referralHandle
            body["profile_photo"] = profilePhoto
            body["share_location"] = shareLocation
            if let ownerPasswords { body["passwords"] = ownerPasswords }
            let reply = try await request(ownerPasswords != nil ? "owner-signin" : (signUp ? "signup" : "signin"), body: body, authenticated: false)
            guard authenticationID == operation, !Task.isCancelled else { return }
            guard let token = reply.token, let member = reply.profile else { throw failure("Could not sign in. Please try again.") }
            session = AccountSession(access_token: token, refresh_token: token, cachedProfile: member)
            profile = member
            messages = []; members = []; communityMembers = []
            loadReadState()
            dismissedMessageIDs = []
            try save()
        } catch {
            guard authenticationID == operation else { return }
            clearLocalSession()
            let networkError = error as NSError
            if Task.isCancelled || error is CancellationError { notice = "Sign-in cancelled. You can try again." }
            else if networkError.domain == NSURLErrorDomain, networkError.code == NSURLErrorTimedOut {
                notice = "Sign-in timed out. Check your internet connection and try again."
            } else { notice = error.localizedDescription }
        }
    }
    func cancelAuthentication() {
        guard authenticating else { return }
        authenticationID = UUID(); authenticating = false; busy = false
        clearLocalSession()
        notice = "Sign-in cancelled. Check your connection, then try again."
    }
    func refresh() async {
        guard !refreshing, let expectedSession = session else { return }
        let revision = profileRevision
        refreshing = true
        defer { refreshing = false }
        do {
            if locationSharingPaused, profile?.share_location == true {
                _ = try await request("profile-settings", body: ["share_location": false])
            }
            if communitySharingPaused, profile?.community_enabled == true {
                _ = try await request("community-settings", body: ["enabled": false])
            }
            let reply = try await request("status")
            guard session?.access_token == expectedSession.access_token, revision == profileRevision else { return }
            guard let member = reply.profile else { throw failure("Your account is no longer available.") }
            profile = member
            loadReadState()
            session?.cachedProfile = member
            session?.cachedMessages = Array(messages.prefix(50))
            try save()
            notice = ""
        } catch {
            guard session?.access_token == expectedSession.access_token, revision == profileRevision else { return }
            let error = error as NSError
            let serverCode = error.userInfo["AccountServerCode"] as? String
            if error.domain == "AccountHTTP", error.code == 401,
               serverCode == "SESSION_INVALID" || serverCode == "SESSION_REQUIRED" {
                clearLocalSession()
                notice = error.localizedDescription
            } else {
                notice = "Offline or server unavailable. Your saved login is retained; account updates will retry when connected."
            }
        }
    }
    func clearLocalSession() {
        sessionRevision = UUID(); profileRevision += 1
        session = nil; profile = nil; members = []; messages = []; communityMembers = []
        readMessageIDs = []; dismissedMessageIDs = []
        locationSharingPaused = false; communitySharingPaused = false
        inboxError = ""; communityError = ""; sharingStatus = "Location sharing is off"
        try? save()
    }
    func signOut() async {
        let token = session?.access_token
        clearLocalSession()
        guard let token, let url = URL(string: base) else { return }
        // Revoke the captured token without allowing responses to restore local account state.
        for action in ["presence", "signout"] {
            var request = URLRequest(url: url)
            request.httpMethod = "POST"; request.timeoutInterval = 10
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
            request.httpBody = try? JSONSerialization.data(withJSONObject: ["action": action, "active": false])
            _ = try? await transport.data(for: request)
        }
    }
}

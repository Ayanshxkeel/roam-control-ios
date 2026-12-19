import Foundation

extension AccountStore {
    func loadMembers() async {
        guard profile?.is_owner == true else { return }
        let revision = sessionRevision
        do {
            var all: [MemberProfile] = []
            while true {
                guard revision == sessionRevision else { return }
                let page = try await request("list", body: ["offset": all.count]).members ?? []
                all.append(contentsOf: page)
                if page.count < 40 { break }
            }
            guard revision == sessionRevision else { return }
            members = all
        } catch { notice = error.localizedDescription }
    }
    var suspensionEnd: Date? {
        guard profile?.is_owner != true, let value = profile?.suspended_until else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: value) ?? ISO8601DateFormatter().date(from: value)
    }
    var isSuspended: Bool { (suspensionEnd ?? .distantPast) > Date() }
    func suspend(_ member: MemberProfile, hours: Double) async -> Bool {
        guard profile?.is_owner == true, !busy else { return false }
        busy = true; defer { busy = false }
        do {
            _ = try await request("suspend", body: ["id": member.id.uuidString, "hours": hours])
            notice = "Account suspended for \(hours) hours."
            await loadMembers()
            return true
        } catch { notice = error.localizedDescription; return false }
    }
    func deleteMember(_ member: MemberProfile) async {
        busy = true; defer { busy = false }
        do { _ = try await request("delete", body: ["id": member.id.uuidString]); await loadMembers() }
        catch { notice = error.localizedDescription }
    }
    func send(_ text: String, to member: MemberProfile) async -> Bool {
        guard !busy else { return false }
        busy = true; notice = ""
        defer { busy = false }
        let body = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !body.isEmpty else { return false }
        do { _ = try await request("message", body: ["id": member.id.uuidString, "body": body]); notice = "Message saved to \(member.username)’s inbox."; return true }
        catch { notice = error.localizedDescription; return false }
    }
    func broadcast(_ text: String, requestID: UUID) async -> Bool {
        guard profile?.is_owner == true, !busy else { return false }
        busy = true; notice = ""
        defer { busy = false }
        do {
            let result = try await request("broadcast", body: ["body": text, "request_id": requestID.uuidString])
            notice = "Notification sent to \(result.sent_count ?? 0) users’ inboxes."
            return true
        } catch { notice = error.localizedDescription; return false }
    }

    func presence(active: Bool, spoof: SelectedCoordinate?, reported: SelectedCoordinate?) async {
        guard let current = profile, !current.is_owner else { return }
        let revision = profileRevision
        var body: [String: Any] = ["active": active]
        if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
           let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String {
            body["app_version"] = version
            body["app_build"] = build
        }
        if active, canShareLocation, let point = spoof ?? reported, point.isValid {
            body["latitude"] = point.latitude; body["longitude"] = point.longitude
            body["spoofing"] = spoof != nil
        }
        do {
            let result = try await request("presence", body: body)
            if profile?.id == current.id, revision == profileRevision, let updated = result.profile {
                profile = updated; session?.cachedProfile = updated
                if active && canShareLocation {
                    sharingStatus = body["latitude"] == nil ? "Waiting for device location or an active spoof" : "Location report uploaded"
                }
            }
        } catch { sharingStatus = "Could not upload location: " + error.localizedDescription }
    }
    func updateSharing(_ enabled: Bool) async {
        profileRevision += 1
        if !enabled, let id = profile?.id {
            locationSharingPaused = true
            UserDefaults.standard.set(true, forKey: "locationPrivacyOff.\(id)")
        }
        busy = true; defer { busy = false }
        do {
            let result = try await request("profile-settings", body: ["share_location": enabled])
            if let updated = result.profile {
                profile = updated; session?.cachedProfile = updated
                if enabled { locationSharingPaused = false; UserDefaults.standard.removeObject(forKey: "locationPrivacyOff.\(updated.id)") }
                try save()
            }
        } catch { notice = error.localizedDescription }
    }

    func updateCommunity(_ enabled: Bool) async -> Bool {
        profileRevision += 1
        if !enabled, let id = profile?.id {
            communitySharingPaused = true; communityMembers = []
            UserDefaults.standard.set(true, forKey: "communityPrivacyOff.\(id)")
        }
        busy = true; notice = ""
        defer { busy = false }
        do {
            let result = try await request("community-settings", body: ["enabled": enabled, "keep_for_owner": enabled])
            if let member = result.profile {
                profile = member; session?.cachedProfile = member
                if enabled { communitySharingPaused = false; UserDefaults.standard.removeObject(forKey: "communityPrivacyOff.\(member.id)") }
                try save()
                presenceRequestID = UUID()
            }
            return true
        } catch { notice = error.localizedDescription; return false }
    }
    func loadCommunity() async {
        guard !communityLoading else { return }
        guard canUseCommunity else { communityMembers = []; return }
        let revision = sessionRevision, privacyRevision = profileRevision
        communityLoading = true
        defer { communityLoading = false }
        do {
            var all: [MemberProfile] = []
            while true {
                guard revision == sessionRevision, privacyRevision == profileRevision else { return }
                let page = try await request("community-list", body: ["offset": all.count]).members ?? []
                all += page
                if page.count < 40 { break }
            }
            guard canUseCommunity, revision == sessionRevision, privacyRevision == profileRevision else { return }
            communityMembers = all
            communityError = ""
        } catch {
            guard revision == sessionRevision, privacyRevision == profileRevision else { return }
            communityMembers = []; communityError = error.localizedDescription; notice = error.localizedDescription
            if (error as NSError).code == 403 { await refresh() }
        }
    }
    func removeFromCommunity(_ member: MemberProfile, blocked: Bool) async {
        busy = true; defer { busy = false }
        do {
            _ = try await request("community-remove", body: ["id": member.id.uuidString, "blocked": blocked])
            await loadMembers()
        } catch { notice = error.localizedDescription }
    }

    func loadMessages() async {
        guard !inboxLoading, let expectedSession = session else { return }
        inboxLoading = true
        defer { inboxLoading = false }
        do {
            var all: [OwnerMessage] = []
            var offset = 0
            while !Task.isCancelled {
                let page = try await request("inbox", body: ["offset": offset]).messages ?? []
                all += page; offset += page.count
                if page.count < 100 { break }
            }
            guard !Task.isCancelled, session?.access_token == expectedSession.access_token else { return }
            var ids = Set<UUID>()
            messages = all.filter { ids.insert($0.id).inserted }
            session?.cachedMessages = Array(messages.prefix(50))
            try save()
            inboxError = ""
        } catch {
            guard session?.access_token == expectedSession.access_token, !Task.isCancelled else { return }
            inboxError = "Could not refresh messages: " + error.localizedDescription
        }
    }

    func submitDestination(_ destination: String, kind: String, requestID: UUID) async throws {
        _ = try await request("safety-submit", body: ["destination": destination, "kind": kind, "request_id": requestID.uuidString])
    }
    func fetchMember(_ id: UUID) async throws -> MemberProfile {
        guard let member = try await request("owner-profile", body: ["id": id.uuidString]).profile else { throw failure("Account no longer available.") }
        return member
    }
    func safetyHistory(for id: UUID) async throws -> [SafetyReport] {
        let revision = sessionRevision
        var all: [SafetyReport] = []
        while true {
            guard revision == sessionRevision else { throw CancellationError() }
            let page = try await request("safety-history", body: ["id": id.uuidString, "offset": all.count]).reports ?? []
            all += page
            if page.count < 100 { return all }
        }
    }

}

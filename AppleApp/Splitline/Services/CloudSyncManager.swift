import Foundation
import Observation

private final class NotificationObserverToken: @unchecked Sendable {
    private let token: NSObjectProtocol

    init(token: NSObjectProtocol) {
        self.token = token
    }

    deinit {
        NotificationCenter.default.removeObserver(token)
    }
}

@MainActor
@Observable
final class CloudSyncManager {
    private static let storeKey = "splitline_cloud_state_v1"
    private static let maxEncodedBytes = 850_000

    var statusLabel: String = "iCloud KVS Ready"
    var lastSyncedAt: Date?
    var onExternalStateReceived: ((PersistedState) -> Void)?

    private let store = NSUbiquitousKeyValueStore.default
    @ObservationIgnored private var observerToken: NotificationObserverToken?
    @ObservationIgnored private var debouncePushTask: Task<Void, Never>?
    @ObservationIgnored private var hasStarted = false

    func start() {
        guard !hasStarted else { return }
        hasStarted = true
        let token = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: store,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, let state = self.pullState() else { return }
                self.lastSyncedAt = Date()
                self.statusLabel = "Synced from iCloud · \(Date().formatted(date: .omitted, time: .shortened))"
                self.onExternalStateReceived?(state)
            }
        }
        observerToken = NotificationObserverToken(token: token)
        store.synchronize()
    }

    func pullState() -> PersistedState? {
        store.synchronize()
        guard let data = store.data(forKey: Self.storeKey) else {
            return nil
        }
        guard let decoded = try? JSONDecoder().decode(PersistedState.self, from: data) else {
            return nil
        }
        lastSyncedAt = Date()
        statusLabel = "iCloud Synced · \(Date().formatted(date: .omitted, time: .shortened))"
        return decoded
    }

    func pushState(_ state: PersistedState) {
        debouncePushTask?.cancel()
        debouncePushTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(900))
            guard let self, !Task.isCancelled else { return }
            self.writeStateToCloud(state)
        }
    }

    func pushStateImmediately(_ state: PersistedState) {
        debouncePushTask?.cancel()
        debouncePushTask = nil
        writeStateToCloud(state)
    }

    private func writeStateToCloud(_ state: PersistedState) {
        var compactState = state
        let encoder = JSONEncoder()
        if var encoded = try? encoder.encode(compactState) {
            if encoded.count > Self.maxEncodedBytes && compactState.sessions.count > 60 {
                compactState.sessions = Array(compactState.sessions.prefix(60))
                encoded = (try? encoder.encode(compactState)) ?? encoded
            }
            if encoded.count <= Self.maxEncodedBytes {
                store.set(encoded, forKey: Self.storeKey)
                store.synchronize()
                let now = Date()
                lastSyncedAt = now
                statusLabel = "iCloud Synced · \(now.formatted(date: .omitted, time: .shortened))"
            } else {
                statusLabel = "Local Backup Active (> iCloud 1 MB limit)"
            }
        }
    }
}

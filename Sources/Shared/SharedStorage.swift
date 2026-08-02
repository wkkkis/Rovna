import Foundation

/// Key-value storage shared by the app, the widgets and the intents.
///
/// Backed by plain JSON files inside the App Group container rather than
/// `UserDefaults(suiteName:)`. CFPreferences refuses to serve a group
/// domain unless the entitlement is fully provisioned, and instead of
/// failing loudly it logs
///
///     Using kCFPreferencesAnyUser with a container is only allowed for
///     System Containers, detaching from cfprefsd
///
/// and hands every process its own detached copy - the app saves a task
/// and the widget reads a different store. Files in the same container
/// have no such rule: if the container is reachable at all, both
/// processes see the same bytes.
///
/// With no container (App Groups not provisioned, e.g. a free personal
/// team) it falls back to the app's own defaults: the app stays correct
/// and fast, only widget sync is lost, and the settings screen says so.
struct SharedStorage: Sendable {
    static let shared = SharedStorage()

    /// Directory inside the App Group container, or nil when unavailable.
    private static let directory: URL? = {
        guard let container = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: APP_GROUP_ID) else { return nil }
        let folder = container.appendingPathComponent("store", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            // Prove it is writable, not merely present: Xcode can add the
            // entitlement locally while the profile does not carry it.
            let probe = folder.appendingPathComponent(".probe")
            try Data([0]).write(to: probe)
            try? FileManager.default.removeItem(at: probe)
            return folder
        } catch {
            return nil
        }
    }()

    static var isShared: Bool { directory != nil }

    private var directory: URL? { Self.directory }
    // UserDefaults is thread-safe by contract; the fallback handle is
    // resolved once and never reassigned.
    private var fallback: UserDefaults { Self.fallbackDefaults }
    nonisolated(unsafe) private static let fallbackDefaults: UserDefaults = .standard

    private func url(for key: String) -> URL? {
        directory?.appendingPathComponent("\(key).json")
    }

    // MARK: - Data

    func data(forKey key: String) -> Data? {
        guard let url = url(for: key) else { return fallback.data(forKey: key) }
        return try? Data(contentsOf: url)
    }

    func set(_ data: Data?, forKey key: String) {
        guard let url = url(for: key) else {
            if let data { fallback.set(data, forKey: key) } else { fallback.removeObject(forKey: key) }
            return
        }
        if let data {
            // Atomic so a widget reading mid-write never sees half a file.
            try? data.write(to: url, options: .atomic)
        } else {
            try? FileManager.default.removeItem(at: url)
        }
    }

    // MARK: - Scalars

    func string(forKey key: String) -> String? {
        guard let data = data(forKey: key) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func set(_ value: String?, forKey key: String) {
        set(value?.data(using: .utf8), forKey: key)
    }

    /// Absent means false, matching `UserDefaults.bool(forKey:)`.
    func bool(forKey key: String) -> Bool {
        string(forKey: key) == "1"
    }

    func set(_ value: Bool, forKey key: String) {
        set(value ? "1" : "0", forKey: key)
    }

    func has(key: String) -> Bool {
        guard let url = url(for: key) else { return fallback.object(forKey: key) != nil }
        return FileManager.default.fileExists(atPath: url.path)
    }

    func remove(key: String) {
        set(nil as Data?, forKey: key)
    }
}

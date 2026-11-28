import Foundation

enum CloudSyncIdentityPolicy {
    static func containerIdentifier(
        bundleIdentifier: String?, services: [String]?, containers: [String]?
    ) -> String? {
        guard let bundleIdentifier,
            ["com.zachthinks.zlaunch", "com.zachthinks.zlaunch.dev"].contains(bundleIdentifier),
            services?.contains("CloudKit") == true,
            containers == ["iCloud." + bundleIdentifier]
        else { return nil }
        return "iCloud." + bundleIdentifier
    }
}

import Foundation
import Testing
@testable import Tinycast

extension CloudSyncTests {
    @Test func forkIdentityAndLocalSecrets() {
        let releaseID = "com.zachthinks.zlaunch"
        let devID = "com.zachthinks.zlaunch.dev"
        func container(_ bundle: String?, _ services: [String]?, _ containers: [String]?) -> String? {
            CloudSyncIdentityPolicy.containerIdentifier(
                bundleIdentifier: bundle, services: services, containers: containers)
        }
        for identity in [releaseID, devID] {
            #expect(container(identity, ["CloudKit"], ["iCloud." + identity]) == "iCloud." + identity,
                "a matching fork identity can use its own container: \(identity)")
        }
        for identity in [
            "com.abueammar.tinycast", "com.zachthinks.zlaunch.preview", "com.zachthinks.zlaunch.dev.extra"
        ] {
            #expect(container(identity, ["CloudKit"], ["iCloud." + identity]) == nil,
                "a different identity is rejected: \(identity)")
        }
        #expect(container(nil, ["CloudKit"], ["iCloud." + releaseID]) == nil, "a missing bundle identity is rejected")
        #expect(container(releaseID, nil, ["iCloud." + releaseID]) == nil, "missing service entitlement is rejected")
        #expect(container(releaseID, ["CloudDocuments"], ["iCloud." + releaseID]) == nil, "a different cloud service is rejected")
        #expect(container(releaseID, ["CloudKit"], nil) == nil, "missing container entitlement is rejected")
        #expect(container(releaseID, ["CloudKit"], ["iCloud.com.abueammar.tinycast"]) == nil, "an upstream container is rejected")
        #expect(container(releaseID, ["CloudKit"], ["iCloud." + releaseID, "iCloud.com.abueammar.tinycast"]) == nil,
            "additional foreign containers are rejected")
        #expect(container(releaseID, ["CloudKit"], ["iCloud." + devID]) == nil, "Release cannot use Dev's container")
        #expect(container(devID, ["CloudKit"], ["iCloud." + releaseID]) == nil, "Dev cannot use Release's container")
        #expect(SyncSettingScope.category(of: .secureItemsIdleSeconds) == nil
                && SyncSettingScope.category(of: .secureItemsClipboardSeconds) == nil, "Secure Items settings stay local")
        #expect(!SyncSettingScope.syncedKeys.contains(SettingsFileKey.secureItemsIdleSeconds.rawValue)
                && !SyncSettingScope.syncedKeys.contains(SettingsFileKey.secureItemsClipboardSeconds.rawValue),
                    "Secure Items settings are absent from the sync key list")

    }
}

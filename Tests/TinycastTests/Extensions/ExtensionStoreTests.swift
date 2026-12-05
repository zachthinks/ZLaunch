import Testing
@testable import Tinycast
import Foundation

/// The parts of installing from the store or from GitHub that can be checked without a network.
@MainActor
struct ExtensionStoreTests {

    @Test func customBehavior() {
        Self.gitHubSourceParsing()
        Self.gitHubURLs()
        Self.storeResponse()
        Self.gitHubTree()
        Self.packageManagers()
        Self.abbreviation()

    }

    // MARK: - A GitHub source

    static func gitHubSourceParsing() {

        let plain = ExtensionGitHubSource("https://github.com/someone/coffee")
        #expect(plain?.owner == "someone" && plain?.repository == "coffee", "a repository URL parses")
        #expect(plain?.path == "", "and builds the root")
        #expect(plain?.ref == ExtensionGitHubSource.defaultRef, "of the default branch")

        #expect(ExtensionGitHubSource("someone/coffee")?.owner == "someone", "owner/repo alone parses")
        #expect(ExtensionGitHubSource("www.github.com/someone/coffee")?.repository == "coffee", "so does www")
        #expect(ExtensionGitHubSource("https://github.com/someone/coffee.git")?.repository == "coffee",
            "a clone URL drops its .git")
        #expect(ExtensionGitHubSource("git@github.com:someone/coffee.git")?.repository == "coffee", "an SSH remote parses")
        #expect(ExtensionGitHubSource("https://github.com/someone/coffee/?tab=readme#install")?.repository
                == "coffee", "a trailing slash, query or fragment is ignored")
        #expect(ExtensionGitHubSource("someone/my.extension")?.repository == "my.extension", "a repository name may hold a dot")

        let folder = ExtensionGitHubSource(
            "https://github.com/raycast/extensions/tree/main/extensions/coffee")
        #expect(folder?.ref == "main", "a tree link keeps its ref")
        #expect(folder?.path == "extensions/coffee", "and its folder")

        let branch = ExtensionGitHubSource("github.com/me/repo/tree/dev")
        #expect(branch?.ref == "dev" && branch?.path == "", "a branch link builds that branch's root")

        #expect(ExtensionGitHubSource("not a url") == nil, "junk is rejected")
        #expect(ExtensionGitHubSource("raycast") == nil, "a bare owner is rejected")
        #expect(ExtensionGitHubSource("https://gitlab.com/me/repo") == nil, "another host is rejected")
        #expect(ExtensionGitHubSource("github.com/me/repo/blob/main/package.json") == nil, "a file link is rejected")
        #expect(ExtensionGitHubSource("me/repo/tree") == nil, "a tree link needs its ref")

        #expect(folder?.summary == "raycast/extensions/extensions/coffee at main", "the summary names the folder and ref")
        #expect(plain?.summary == "someone/coffee on its default branch", "and says when it follows the default branch")
    }

    static func gitHubURLs() {

        guard let folder = ExtensionGitHubSource("raycast/extensions/tree/main/extensions/coffee"),
            let root = ExtensionGitHubSource("someone/coffee")
        else {
            Issue.record("the fixtures parse")
            return
        }

        let url = folder.treeURL(sha: "abc", recursive: true)?.absoluteString ?? ""
        #expect(url.hasPrefix("https://api.github.com/repos/raycast/extensions/git/trees/abc"), "the tree URL is built")
        #expect(url.contains("recursive=1"), "recursive is requested")
        #expect(folder.treeURL(sha: "abc")?.absoluteString.contains("recursive") == false, "and omitted otherwise")

        #expect(folder.rawURL(for: "src/index.ts")?.absoluteString
                == "https://raw.githubusercontent.com/raycast/extensions/main/extensions/coffee/src/index.ts",
                    "a file in a folder is addressed by ref")
        #expect(root.rawURL(for: "package.json")?.absoluteString
                == "https://raw.githubusercontent.com/someone/coffee/HEAD/package.json",
                    "a file at the root has no empty segment")
        #expect(root.rawURL(for: "assets/my icon.png")?.absoluteString.hasSuffix("assets/my%20icon.png")
                == true, "a space is escaped")
    }

    // MARK: - Raycast's store

    static let storePayload = """
        {"data":[
          {"id":"abc","name":"coffee","title":"Coffee","description":"Prevent sleep",
           "author":{"name":"Max Schmidt","handle":"mooxl"},
           "icons":{"light":"https://files.raycast.com/icon","dark":null},
           "commands":[{"name":"caffeinate"},{"name":"decaffeinate"}],
           "download_count":124218,"status":"active",
           "download_url":"https://example.com/coffee.zip",
           "commit_sha":"c325a1a","relative_path":"extensions/coffee/"},
          {"id":"def","name":"gone","title":"Gone","status":"active"},
          {"id":"ghi","name":"dead","title":"Dead","status":"kill_listed",
           "download_url":"https://example.com/dead.zip"}
        ]}
        """

    static func storeResponse() {

        guard let listings = try? ExtensionStoreResponse.parseStore(Data(storePayload.utf8)) else {
            Issue.record("the store payload parses")
            return
        }
        #expect(listings.count == 1, "only installable entries survive")

        guard let coffee = listings.first else { return }
        #expect(coffee.title == "Coffee", "the title is read")
        #expect(coffee.author == "Max Schmidt", "the author's name wins over the handle")
        #expect(coffee.commandCount == 2, "commands are counted")
        #expect(coffee.downloadCount == 124_218, "downloads are read")
        let icon = "https://files.raycast.com/icon"
        #expect(coffee.iconURL(isDark: false)?.absoluteString == icon, "the icon resolves")
        // The fixture's `dark` is null, so the other side has to stand in for it.
        #expect(coffee.iconURL(isDark: true)?.absoluteString == icon, "a missing side falls back")
        #expect(coffee.downloadURL.absoluteString == "https://example.com/coffee.zip", "the download is the zip")
        #expect(coffee.commitSHA == "c325a1a", "the version is read")
        #expect(coffee.commands.map(\.name) == ["caffeinate", "decaffeinate"], "command names survive for the detail screen")
        #expect(coffee.commands.first?.title == "caffeinate", "a missing command title uses its name")
        #expect(coffee.categories.isEmpty && coffee.storeURL == nil, "optional detail fields can be absent")

        let detailed = """
            {"data":[{"id":"detail","name":"notes","title":"Notes","status":"active",
             "download_url":"https://example.com/notes.zip","categories":["Productivity"],
             "store_url":"https://www.raycast.com/me/notes","source_url":"https://github.com/me/notes",
             "owner":{"handle":"team"},"author":{"handle":"me","avatar":"https://example.com/avatar"},
             "metadata":["https://example.com/screenshot"],"updated_at":1000,
             "contributors":[{"name":"A Contributor"}],"readme_url":"https://github.com/me/notes/README.md",
             "commands":[{"name":"create","title":"Create Note","description":"Write a note"}]}],
             "total_results":11}
            """
        let firstPage = try? ExtensionStoreResponse.parsePage(Data(detailed.utf8), page: 1, browsing: false)
        let lastPage = try? ExtensionStoreResponse.parsePage(Data(detailed.utf8), page: 2, browsing: false)
        #expect(firstPage?.hasMore == true, "the total count enables another search page")
        #expect(lastPage?.hasMore == false, "the last search page stops pagination")
        #expect(firstPage?.listings.first?.categories == ["Productivity"], "categories survive")
        #expect(firstPage?.listings.first?.commands.first?.summary == "Write a note", "command descriptions survive")
        #expect(firstPage?.listings.first?.commands.first?.title == "Create Note", "command titles survive")
        #expect(firstPage?.listings.first?.storeURL?.host == "www.raycast.com", "store links survive")
        #expect(firstPage?.listings.first?.sourceURL?.host == "github.com", "source links survive")
        #expect(firstPage?.listings.first?.ownerHandle == "team", "detail lookup uses the owner, not the author")
        #expect(firstPage?.listings.first?.screenshots.count == 1, "screenshots survive")
        #expect(firstPage?.listings.first?.contributors == ["A Contributor"], "contributors survive")
        #expect(firstPage?.listings.first?.updatedAt == Date(timeIntervalSince1970: 1000), "updated dates survive")
        #expect(firstPage?.listings.first?.readmeURL?.lastPathComponent == "README.md", "README links survive")
        if let listing = firstPage?.listings.first {
            do {
                let encoded = try JSONEncoder().encode(listing)
                let received = try JSONDecoder().decode(ExtensionListing.self, from: encoded)
                #expect(received == listing, "Settings IPC preserves commands and all Store metadata")
            } catch {
                Issue.record("Store listing crosses Settings IPC: \(error)")
            }
        } else {
            Issue.record("Store listing exists for Settings IPC")
        }
        #expect(ExtensionStoreResponse.scopedQuery("github",
            category: "Developer Tools") == "category:\"Developer Tools\" github", "category searches quote multiword categories")
        #expect(ExtensionStoreResponse.scopedQuery("github", category: nil) == "github",
            "all categories leave ordinary searches alone")
        let fullPage = "{\"data\":[" + Array(repeating:
            "{\"id\":\"gone\",\"name\":\"gone\",\"status\":\"kill_listed\"}", count: 25).joined(separator: ",") + "]}"
        let filteredPage = try? ExtensionStoreResponse.parsePage(Data(fullPage.utf8), page: 1, browsing: true)
        #expect(filteredPage?.hasMore == true, "filtered entries do not prematurely end browsing")
        #expect(filteredPage?.listings.isEmpty == true, "de-listed entries stay hidden in browsing")
        #expect((try? ExtensionStoreResponse.parsePage(Data(storePayload.utf8), page: 1,
            browsing: true))?.hasMore == false, "a short browse page stops pagination")
        #expect(ExtensionStoreResponse.browseURL(page: 3)?.absoluteString.contains("platform=macOS&page=3") == true,
            "browse URLs request macOS and the chosen page")

        #expect((try? ExtensionStoreResponse.parseStore(Data("{".utf8))) == nil, "a truncated body throws")

        let url = ExtensionStoreResponse.searchURL(query: "co ffee", page: 2)?.absoluteString ?? ""
        #expect(url.contains("q=co%20ffee"), "the query is escaped")
        #expect(url.contains("page=2"), "the page is passed")
        // Case-sensitive: "macos" matches only extensions listing no platforms.
        #expect(url.contains("platform=macOS"), "macOS is requested, as the endpoint spells it")

        #expect(ExtensionStoreResponse.lookupURL(handle: "raycast", name: "github")?.absoluteString
                == "https://www.raycast.com/api/v1/extensions/raycast/github", "a lookup addresses the handle and name")
        #expect(ExtensionStoreResponse.lookupURL(handle: "", name: "github") == nil, "a lookup without a handle is refused")

        let entry = """
            {"id":"abc","name":"coffee","commit_sha":"d4e5","status":"active",
             "download_url":"https://example.com/coffee.zip"}
            """
        #expect((try? ExtensionStoreResponse.parseEntry(Data(entry.utf8)))??.commitSHA == "d4e5",
            "a lookup's single entry parses")
        let delisted = """
            {"id":"abc","name":"coffee","status":"kill_listed",
             "download_url":"https://example.com/coffee.zip"}
            """
        #expect((try? ExtensionStoreResponse.parseEntry(Data(delisted.utf8))) == .some(nil), "a de-listed lookup offers nothing")
    }

    // MARK: - GitHub trees

    static func gitHubTree() {

        let payload = """
            {"tree":[{"path":"src","type":"tree","sha":"t1","mode":"040000"},
                     {"path":"package.json","type":"blob","sha":"b1","mode":"100644"},
                     {"path":"bin/helper","type":"blob","sha":"b2","mode":"100755"},
                     {"path":"src/index.ts","type":"blob","sha":"b3","mode":"100644"}],"truncated":false}
            """
        guard let tree = try? ExtensionGitHubSource.parseTree(Data(payload.utf8)) else {
            Issue.record("a tree parses")
            return
        }
        #expect(tree.tree.count == 4, "every entry parses")
        #expect(tree.tree[0].isDirectory, "a directory is flagged")
        #expect(tree.tree[1].isFile, "a file is flagged")
        #expect(!tree.tree[0].isFile, "a directory is not a file")
        #expect(tree.tree[2].isExecutable, "an executable blob keeps its mode")
        #expect(!tree.tree[1].isExecutable, "an ordinary blob is not executable")
        // A recursive listing carries nested paths, which is what makes one call enough.
        #expect(tree.tree[3].path == "src/index.ts", "nested paths survive")
        #expect(tree.directorySHA(named: "src") == "t1", "a directory is found by name")
        #expect(tree.directorySHA(named: "package.json") == nil, "a file is not found as a directory")

        // GitHub answers a rate limit or a bad ref with an object where a tree was expected.
        let rejection = #"{"message":"API rate limit exceeded"}"#
        do {
            _ = try ExtensionGitHubSource.parseTree(Data(rejection.utf8))
            Issue.record("a rejection throws")
        } catch {
            #expect(error.localizedDescription.contains("rate limit"), "a rejection surfaces GitHub's own words")
        }

        // A truncated listing is a prefix; installing from it would silently drop files.
        let truncated = #"{"tree":[],"truncated":true}"#
        #expect((try? ExtensionGitHubSource.parseTree(Data(truncated.utf8)))?.truncated == true, "truncation is reported")
    }

    // MARK: - Package managers

    static func packageManagers() {

        #expect(ExtensionPackageManager.allCases.first == .automatic, "automatic is first")
        #expect(ExtensionPackageManager.allCases.filter { $0 != .automatic }
                .allSatisfy { !$0.executableName.isEmpty }, "every real manager has an executable")
        #expect(ExtensionPackageManager.allCases.filter { $0 != .automatic }
                .allSatisfy { !$0.installArguments.isEmpty }, "every real manager can install")
        #expect(ExtensionPackageManager.allCases.filter { $0 != .automatic }
                .allSatisfy { $0.buildArguments == ["run", "build"] }, "every real manager runs the build script")
        // An extension's postinstall is code we never asked to run.
        #expect(ExtensionPackageManager.allCases.filter { $0 != .automatic }
                .allSatisfy { $0.installArguments.contains("--ignore-scripts") }, "installs skip lifecycle scripts")
        #expect(Set(ExtensionPackageManager.preferenceOrder)
                == Set(ExtensionPackageManager.allCases.filter { $0 != .automatic }),
                    "the preference order covers every real manager")
        #expect(ExtensionPackageManager.preferenceOrder.last == .npm, "npm is the last resort")
        #expect(ExtensionPackageManager.searchPaths.contains("/opt/homebrew/bin"), "homebrew is on the search path")
        #expect(ExtensionPackageManager.searchPaths.contains("/usr/local/bin"), "so is Intel homebrew")
        #expect(ExtensionPackageManager.searchPaths.contains { $0.hasSuffix(".volta/bin") }, "and a version manager's shims")

        // Resolution reads the real filesystem, so only its shape is asserted here.
        let resolved = ExtensionPackageManager.npm.resolve()
        #expect(resolved == nil || resolved?.manager == .npm, "resolution returns the manager it found")
    }

    static func abbreviation() {

        #expect(ExtensionListing.abbreviate(942) == "942", "under a thousand is exact")
        #expect(ExtensionListing.abbreviate(124_218) == "124k", "thousands are k")
        #expect(ExtensionListing.abbreviate(1_240_000) == "1.2M", "millions keep a decimal")
        #expect(ExtensionListing.abbreviate(24_000_000) == "24M", "big millions don't")
        #expect(ExtensionListing.abbreviate(0) == "0", "zero is zero")
    }

    // MARK: - Helpers

}

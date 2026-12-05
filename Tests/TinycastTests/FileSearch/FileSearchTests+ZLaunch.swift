import AppKit
import Carbon
import Foundation
import Testing

@testable import Tinycast

extension FileSearchTests {
    static func usefulFiles() {
        let home = URL(filePath: "/Users/test")
        for name in ["App.swift", "main.tsx", "config.yaml", "Cargo.toml", "Makefile", "notes.md"] {
            #expect(FileSearchFilter.useful.accepts(contentType: nil, isDirectory: false, filename: name),
                   "project file survives: \(name)")
        }
        #expect(!FileSearchFilter.useful.accepts(contentType: nil, isDirectory: false, filename: "opaque.weirdblob"),
               "unknown files need Everything")
        let folder = home.appending(path: "Project [old]*")
        let ignore = FileSearchIgnoreList(patterns: [FileSearchIgnoreList.folderPattern(folder)], homeDirectory: home)
        #expect(ignore.excludes(name: "main.swift", path: folder.appending(path: "main.swift").path),
               "folder exclusion escapes glob characters")
        #expect(!ignore.excludes(name: "main.swift", path: home.appending(path: "Project o/main.swift").path),
               "folder exclusion cannot spread to another project")
    }

    @Test @MainActor func customUsefulFiles() { Self.usefulFiles() }
}

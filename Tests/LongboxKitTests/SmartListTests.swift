import Foundation
import Testing

@testable import LongboxKit

@Suite struct SmartListTests {
  @Test func savesASearch() throws {
    let library = try ScannedLibrary().library
    try library.createSmartList(named: "Unread Image", query: "publisher:Image read:no")
    let list = try library.smartList(named: "unread image")
    #expect(list.slug == "unread-image")
    #expect(list.query == "publisher:Image read:no")
    #expect(list.created != nil)
    #expect(try library.smartLists().map(\.name) == ["Unread Image"])
  }

  @Test func refusesAQueryItCantRead() throws {
    let library = try ScannedLibrary().library
    #expect(throws: LongboxError.self) { try library.createSmartList(named: "Bad", query: "read:maybe") }
  }

  @Test func findsItsIssues() throws {
    let scanned = try ScannedLibrary()
    let list = try scanned.library.createSmartList(named: "DC", query: "publisher:DC")
    #expect(try scanned.library.issues(in: list, index: scanned.index).map(\.series) == ["Sandman, The"])
  }

  @Test func deletesASmartList() throws {
    let library = try ScannedLibrary().library
    try library.createSmartList(named: "DC", query: "publisher:DC")
    try library.deleteSmartList(named: "DC")
    #expect(try library.smartLists().isEmpty)
    #expect(throws: LongboxError.noSuchList("DC")) { try library.smartList(named: "DC") }
  }

  @Test func writesTheSpecFormat() throws {
    let library = try ScannedLibrary().library
    try library.createSmartList(named: "Unread Image", query: "publisher:Image read:no")
    let file = library.stateFolder.appending(path: "smart-lists/unread-image.yml")
    let yaml = try String(contentsOf: file, encoding: .utf8)
    #expect(yaml.hasPrefix("---\nname: Unread Image\nquery: publisher:Image read:no\ncreated: '"))
  }
}

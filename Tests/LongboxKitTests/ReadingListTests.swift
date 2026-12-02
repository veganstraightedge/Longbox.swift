import Foundation
import Testing

@testable import LongboxKit

@Suite struct ReadingListTests {
  private let sagaOne = "Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz"
  private let sandman = "Publishers/DC Comics/Sandman, The v02 (1989)/Sandman, The v02 001 (1989).cbz"

  @Test func createsAList() throws {
    let library = try ScannedLibrary().library
    let list = try library.createReadingList(named: "Summer Reading")
    #expect(list.slug == "summer-reading")
    #expect(list.items.isEmpty)
    #expect(FileManager.default.fileExists(atPath: library.stateFolder.appending(path: "lists/summer-reading.yml").path))
    #expect(try library.readingLists().map(\.name) == ["Summer Reading"])
  }

  @Test func givesAClashingNameItsOwnFile() throws {
    let library = try ScannedLibrary().library
    try library.createReadingList(named: "Saga")
    let second = try library.createReadingList(named: "saga!")
    #expect(second.slug == "saga-2")
  }

  @Test func findsAListByNameOrSlug() throws {
    let library = try ScannedLibrary().library
    try library.createReadingList(named: "Summer Reading")
    #expect(try library.readingList(named: "summer reading").name == "Summer Reading")
    #expect(try library.readingList(named: "summer-reading").name == "Summer Reading")
    #expect(throws: LongboxError.noSuchList("Winter")) { try library.readingList(named: "Winter") }
  }

  @Test func keepsItemsInOrderWithRepeats() throws {
    let scanned = try ScannedLibrary()
    var list = try scanned.library.createReadingList(named: "Summer")
    list.items.append(try scanned.issue(sagaOne).reference)
    list.items.append(try scanned.issue(sandman).reference)
    list.items.append(try scanned.issue(sagaOne).reference)
    try scanned.library.save(&list)

    let reread = try scanned.library.readingList(named: "Summer")
    #expect(reread.items.map(\.path) == [sagaOne, sandman, sagaOne])
    #expect(reread.items[0] == (try scanned.issue(sagaOne).reference))
    #expect(reread.updated != nil)
    #expect(reread.created != nil)
  }

  @Test func movesAndRemovesItems() throws {
    var list = Longbox.ReadingList(slug: "summer", name: "Summer")
    list.items = ["a", "b", "c"].map { Longbox.IssueReference(root: "main", path: $0) }
    try list.moveItem(from: 0, to: 2)
    #expect(list.items.map(\.path) == ["b", "c", "a"])
    try list.removeItem(at: 1)
    #expect(list.items.map(\.path) == ["b", "a"])
    #expect(throws: LongboxError.noSuchListItem(5)) { try list.removeItem(at: 5) }
    #expect(throws: LongboxError.noSuchListItem(9)) { try list.moveItem(from: 0, to: 9) }
  }

  @Test func deletesAList() throws {
    let library = try ScannedLibrary().library
    try library.createReadingList(named: "Summer")
    try library.deleteReadingList(named: "Summer")
    #expect(try library.readingLists().isEmpty)
  }

  @Test func writesTheSpecFormat() throws {
    let library = try ScannedLibrary().library
    var list = try library.createReadingList(named: "Summer")
    list.items = [Longbox.IssueReference(root: "archive", path: "Publishers/Image/Saga.cbz", size: 123)]
    try library.save(&list)
    let yaml = try String(contentsOf: library.stateFolder.appending(path: "lists/summer.yml"), encoding: .utf8)
    #expect(yaml.hasPrefix("---\nname: Summer\ncreated: '"))
    #expect(yaml.contains("items:\n- root: archive\n  path: Publishers/Image/Saga.cbz\n  size: 123\n"))
  }
}

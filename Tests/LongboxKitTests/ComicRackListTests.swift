import AEXML
import Foundation
import Testing

@testable import LongboxKit

@Suite struct ComicRackListTests {
  private let jla = "Publishers/DC Comics/Justice League of America v02 (2006)/Justice League of America v02 008 (2007).cbz"
  private let jsa =
    "Publishers/DC Comics/Justice Society of America v03 (2007)/Justice Society of America v03 005 (2007).cbz"

  /// A copy of the lightning library, scanned.
  private func library() throws -> (library: Longbox.Library, index: Longbox.Index) {
    let library = try Longbox.Library(at: Fixtures.copy("lightning"))
    let index = try Longbox.Index(at: Fixtures.temporaryFolder().appending(path: "index.sqlite3"))
    try library.scan(into: index, covers: false)
    return (library, index)
  }

  private func imported(name: String? = nil) throws -> (Longbox.ComicRackImport, Longbox.Library, Longbox.Index) {
    let (library, index) = try library()
    let imported = try Longbox.ComicRackList(library: library, index: index)
      .importList(from: Fixtures.url("cbl/lightning-saga.cbl"), name: name)
    return (imported, library, index)
  }

  @Test func makesAListNamedAsTheReadingListWithEveryBookInOrder() throws {
    let (imported, _, _) = try imported()
    #expect(imported.list.name == "[DC Comics] Lightning Saga (WEB-CBRO)")
    #expect(imported.list.items.count == 6)
  }

  @Test func resolvesBooksByTheirComicVineID() throws {
    let (imported, _, _) = try imported()
    #expect(imported.list.items.first?.path == jla)
  }

  @Test func resolvesBooksBySeriesAndNumberPreferringTheSameYear() throws {
    let (imported, _, _) = try imported()
    #expect(imported.list.items[1].path == jsa)
  }

  @Test func keepsTheBooksItCantFindAsMissingReferences() throws {
    let (imported, _, _) = try imported()
    let missing = Array(imported.list.items[2...])
    #expect(missing.map(\.identifiers.comicVine) == ["109605", "110060", "110767", "111489"])
    #expect(missing.map(\.root) == [nil, nil, nil, nil])
    #expect(
      imported.unresolved.map(\.description) == [
        "Justice League of America #9 (2007)", "Justice Society of America #6 (2007)",
        "Justice League of America #10 (2007)", "Justice Society of America #7 (2007)",
      ])
  }

  @Test func takesAName() throws {
    let (imported, library, _) = try imported(name: "Lightning")
    #expect(try library.readingList(named: "Lightning").items.count == imported.list.items.count)
  }

  @Test func readsAReadingListWithManyBooks() throws {
    let (library, index) = try library()
    let imported = try Longbox.ComicRackList(library: library, index: index)
      .importList(from: Fixtures.url("cbl/extreme-sacrifice.cbl"))
    #expect(imported.list.items.count == 20)
  }

  @Test func refusesAFileThatIsntAComicRackReadingList() throws {
    let (library, index) = try library()
    let file = Fixtures.url("opds-catalog/lanraragi-page-2.xml")
    #expect(throws: LongboxError.notAComicRackList(file.path)) {
      try Longbox.ComicRackList(library: library, index: index).importList(from: file)
    }
  }

  @Test func writesEachIssueWithItsSeriesNumberVolumeYearYearAndIDs() throws {
    let (library, index) = try library()
    var list = try library.createReadingList(named: "Two")
    list.items = try [jsa, jla].map { try #require(try index.issue(root: "main", path: $0)).reference }
    try library.save(&list)
    let file = try Fixtures.temporaryFolder().appending(path: "two.cbl")

    let exported = try Longbox.ComicRackList(library: library, index: index).export(list, to: file)
    #expect(exported.written == 2)
    #expect(exported.leftOut == 0)

    let document = try AEXMLDocument(xml: Data(contentsOf: file))
    #expect(document.root.name == "ReadingList")
    #expect(document.root["Name"].string == "Two")
    let books = document.root["Books"].children
    #expect(
      books.map(\.attributes) == [
        ["Series": "Justice Society of America", "Number": "5", "Volume": "2007", "Year": "2007"],
        ["Series": "Justice League of America", "Number": "8", "Volume": "2007", "Year": "2007"],
      ])
    #expect(books[1]["Database"].attributes == ["Name": "cv", "Issue": "108582"])
  }

  @Test func leavesOutAndCountsMissingItems() throws {
    let (imported, library, index) = try imported()
    let file = try Fixtures.temporaryFolder().appending(path: "lightning.cbl")
    let exported = try Longbox.ComicRackList(library: library, index: index).export(imported.list, to: file)
    #expect(exported.written == 2)
    #expect(exported.leftOut == 4)
  }

  @Test func readsBackAsTheSameList() throws {
    let (imported, library, index) = try imported()
    let file = try Fixtures.temporaryFolder().appending(path: "lightning.cbl")
    let comicRack = Longbox.ComicRackList(library: library, index: index)
    try comicRack.export(imported.list, to: file)
    let again = try comicRack.importList(from: file, name: "Again")
    #expect(again.list.items.prefix(2).map(\.path) == [jla, jsa])
  }
}

import ComicBook
import ComicInfo
import Foundation
import Testing

@testable import LongboxKit

@Suite struct ComicInfoWriterTests {
  private let sagaOne = "library/Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz"

  /// The text of the ComicInfo.xml inside `file`.
  private func comicInfoXML(in file: URL) throws -> String {
    let folder = try Fixtures.temporaryFolder().appending(path: "comic.cb")
    try ComicBook(path: file.path).extract(options: ComicBook.ExtractOptions(to: folder.path))
    return try String(contentsOf: folder.appending(path: "ComicInfo.xml"), encoding: .utf8)
  }

  @Test func keepsElementsItDoesntChange() throws {
    let file = try Fixtures.copy("comics/extra-elements.cbz")
    try Longbox.ComicInfoWriter.write(
      ["Title": "The Will", "Summary": "", "Volume": "2"], to: file, originals: .folder(Fixtures.temporaryFolder()))

    let xml = try comicInfoXML(in: file)
    #expect(xml.contains("<Tags>space opera</Tags>"))
    #expect(xml.contains("<GTIN>9781607066019</GTIN>"))
    #expect(!xml.contains("<Summary>"))
    let title = try #require(xml.range(of: "<Title>The Will</Title>"))
    let series = try #require(xml.range(of: "<Series>Saga</Series>"))
    let volume = try #require(xml.range(of: "<Volume>2</Volume>"))
    #expect(title.lowerBound < series.lowerBound)
    #expect(volume.lowerBound > series.lowerBound)

    let info = try #require(try ComicBook(path: file.path).info())
    #expect(info.title == "The Will")
    #expect(info.volume == 2)
    #expect(info.summary == nil)
    #expect(info.number == "1")
  }

  @Test func editsUnmodelledElements() throws {
    let file = try Fixtures.copy("comics/extra-elements.cbz")
    try Longbox.ComicInfoWriter.write(["Tags": "war"], to: file, originals: .folder(Fixtures.temporaryFolder()))
    #expect(try comicInfoXML(in: file).contains("<Tags>war</Tags>"))
  }

  @Test func refusesAWholeNumberElementThatIsntOne() throws {
    let file = try Fixtures.copy("comics/extra-elements.cbz")
    #expect(throws: LongboxError.invalidValue("Year", "soon")) {
      try Longbox.ComicInfoWriter.write(["Year": "soon"], to: file, originals: .folder(Fixtures.temporaryFolder()))
    }
  }

  @Test func refusesAnElementName() throws {
    let file = try Fixtures.copy("comics/extra-elements.cbz")
    #expect(throws: LongboxError.unknownElement("Not An Element")) {
      try Longbox.ComicInfoWriter.write(
        ["Not An Element": "x"], to: file, originals: .folder(Fixtures.temporaryFolder()))
    }
  }

  @Test func writesIntoAWritableArchive() throws {
    let file = try Fixtures.copy(sagaOne)
    let written = try Longbox.ComicInfoWriter.write(
      ["Title": "The Will"], to: file, originals: .folder(Fixtures.temporaryFolder()))
    #expect(written == file)
    let info = try #require(try ComicBook(path: file.path).info())
    #expect(info.title == "The Will")
    #expect(info.writer == "Brian K. Vaughan")
    #expect(try ComicBook(path: file.path).pages().count == 2)
  }

  @Test func writesAComicInfoIntoAComicWithout() throws {
    let file = try Fixtures.copy("library/Publishers/DC Comics/Sandman, The v02 (1989)/Sandman, The v02 001 (1989).cbz")
    try Longbox.ComicInfoWriter.write(["Series": "The Sandman"], to: file, originals: .folder(Fixtures.temporaryFolder()))
    #expect(try ComicBook(path: file.path).info()?.series == "The Sandman")
  }

  @Test func convertsAReadOnlyArchiveToCBZ() throws {
    let file = try Fixtures.copy("library/Inbox/with_comicinfo.cbr")
    let originals = try Fixtures.temporaryFolder()
    let written = try Longbox.ComicInfoWriter.write(["Title": "Renewed"], to: file, originals: .folder(originals))

    #expect(written.lastPathComponent == "with_comicinfo.cbz")
    #expect(!FileManager.default.fileExists(atPath: file.path))
    #expect(FileManager.default.fileExists(atPath: originals.appending(path: "with_comicinfo.cbr").path))
    #expect(try ComicBook(path: written.path).info()?.title == "Renewed")
  }
}

import ComicBook
import ComicInfo
import Foundation
import Testing

@testable import LongboxKit

@Suite struct ComicInfoWriterTests {
  private let sagaOne = "library/Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz"

  @Test func changesElements() throws {
    let issue = ComicInfo.Issue(number: "1", pageCount: 2, series: "Saga", summary: "War.", year: 2012)
    let changed = try Longbox.ComicInfoWriter.applying(
      ["Title": "The Will", "Summary": "", "Volume": "2", "Characters": "Lying Cat", "Manga": "No"], to: issue)
    #expect(changed.title == "The Will")
    #expect(changed.summary == nil)
    #expect(changed.volume == 2)
    #expect(changed.characters == ["Lying Cat"])
    #expect(changed.manga == .no)
    #expect(changed.series == "Saga")
    #expect(changed.pageCount == 2)
  }

  @Test func refusesAnElementItDoesntKnow() {
    #expect(throws: LongboxError.unknownElement("Mood")) {
      try Longbox.ComicInfoWriter.applying(["Mood": "Happy"], to: ComicInfo.Issue())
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

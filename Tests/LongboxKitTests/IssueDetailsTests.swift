import ComicInfo
import Foundation
import Testing

@testable import LongboxKit

@Suite struct IssueDetailsTests {
  private func details(_ path: String) throws -> Longbox.IssueDetails {
    let library = try Longbox.Library(at: Fixtures.url("library"))
    return try Longbox.IssueDetails.read(
      Fixtures.url("library/\(path)"), root: "main", path: path, cleaner: library.configuration.filenameCleaner)
  }

  @Test func readsTagsAndDetailsFromAName() {
    let cleaner = ComicInfo.FilenameCleaner(publishers: ["Image"])
    let (issue, tags) = Longbox.IssueDetails.parseFilename("Saga_001 (Image) (ADULT) @Favorite", cleaner: cleaner)
    #expect(issue.series == "Saga")
    #expect(issue.number == "1")
    #expect(issue.publisher == "Image")
    #expect(tags == ["@Adult", "@Favorite"])
  }

  @Test func readsComicInfo() throws {
    let saga = try details("Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz")
    #expect(saga.root == "main")
    #expect(saga.path == "Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz")
    #expect(saga.size == 1147)
    #expect(saga.fingerprint == "1f1c794a6a0e2f58c5ee12a9938c8f4fcd10f65727c6a9ef8599e9eb6c5e26c7")
    #expect(saga.format == "cbz")
    #expect(saga.metadataSource == .comicInfo)
    #expect(saga.series == "Saga")
    #expect(saga.number == "1")
    #expect(saga.volume == 1)
    #expect(saga.year == 2012)
    #expect(saga.month == 3)
    #expect(saga.title == "Chapter One")
    #expect(saga.publisher == "Image Comics")
    #expect(saga.writer == "Brian K. Vaughan")
    #expect(saga.penciller == "Fiona Staples")
    #expect(saga.genre == "Science Fiction, Fantasy")
    #expect(saga.characters == "Alana, Marko, Hazel")
    #expect(saga.pageCount == 2)
    #expect(saga.identifiers.metron == "saga-2012-1")
    #expect(saga.identifiers.comicVine == "325014")
    #expect(saga.modified > 0)
  }

  @Test func fallsBackToTheFileAndFolderNames() throws {
    let sandman = try details("Publishers/DC Comics/Sandman, The v02 (1989)/Sandman, The v02 001 (1989).cbz")
    #expect(sandman.metadataSource == .filename)
    #expect(sandman.series == "The Sandman")
    #expect(sandman.volume == 2)
    #expect(sandman.number == "1")
    #expect(sandman.year == 1989)
    #expect(sandman.publisher == "DC Comics")
    #expect(sandman.pageCount == 1)
  }

  @Test func readsAnInboxFileName() throws {
    let saga = try details("Inbox/Saga_002 (Image) (2012) (digital) (Son of Ultron-Empire).cbz")
    #expect(saga.metadataSource == .filename)
    #expect(saga.series == "Saga")
    #expect(saga.number == "2")
    #expect(saga.publisher == "Image")
    #expect(saga.year == 2012)
  }

  @Test func readsAnUnreadableFileByItsName() throws {
    let broken = try details("Inbox/broken.cbz")
    #expect(broken.metadataSource == .filename)
    #expect(broken.series == "broken")
    #expect(broken.pageCount == nil)
  }

  @Test func readsComicInfoFromARARArchive() throws {
    let rar = try details("Inbox/with_comicinfo.cbr")
    #expect(rar.format == "cbr")
    #expect(rar.metadataSource == .comicInfo)
  }

  @Test func takesTheSeriesFromItsFolderWhenTheNameHasNone() {
    #expect(Longbox.IssueDetails.seriesFolderName("Sandman, The v02 (1989)") == "Sandman, The")
    #expect(Longbox.IssueDetails.seriesFolderName("Saga (2012)") == "Saga")
    #expect(Longbox.IssueDetails.seriesFolderName("Saga") == "Saga")
  }

  @Test func makesAReference() throws {
    let saga = try details("Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz")
    #expect(
      saga.reference
        == Longbox.IssueReference(
          root: "main", path: "Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz", size: 1147,
          fingerprint: "1f1c794a6a0e2f58c5ee12a9938c8f4fcd10f65727c6a9ef8599e9eb6c5e26c7",
          identifiers: Longbox.MetadataIdentifiers(metron: "saga-2012-1", comicVine: "325014")))
  }
}

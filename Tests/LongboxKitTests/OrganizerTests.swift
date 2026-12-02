import Foundation
import Testing

@testable import LongboxKit

@Suite struct OrganizerTests {
  private let sagaOneCopy = "Inbox/Saga v01 001 (2012) copy.cbz"
  private let sagaTwo = "Inbox/Saga_002 (Image) (2012) (digital) (Son of Ultron-Empire).cbz"
  private let spiderMan = "Inbox/with_comicinfo.cbr"
  private let broken = "Inbox/broken.cbz"

  private let expected = [
    "Inbox/broken.cbz": "Inbox/broken/broken.cbz",
    "Inbox/Saga_002 (Image) (2012) (digital) (Son of Ultron-Empire).cbz": "Publishers/Image/Saga (2012)/Saga 002 (2012).cbz",
    "Inbox/with_comicinfo.cbr":
      "Publishers/Marvel Comics/Amazing Spider-Man, The v03 (2018)/Amazing Spider-Man, The v03 001 (2018).cbr",
    "Inbox/Saga v01 001 (2012) copy.cbz": "Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz",
  ]

  @Test func plansWithoutMovingOnADryRun() throws {
    let scanned = try ScannedLibrary()
    let moves = try scanned.library.organize(index: scanned.index, dryRun: true)

    #expect(Dictionary(uniqueKeysWithValues: moves.map { ($0.issue.path, $0.destination.path!) }) == expected)
    #expect(moves.first { $0.issue.path == sagaOneCopy }?.outcome == .destinationExists)
    #expect(moves.filter { $0.outcome == .move }.count == 3)
    #expect(FileManager.default.fileExists(atPath: scanned.library.metadataRoot.appending(path: sagaTwo).path))
  }

  @Test func movesFilesAndUpdatesTheIndex() throws {
    let scanned = try ScannedLibrary()
    try scanned.library.organize(index: scanned.index, dryRun: false)

    let root = scanned.library.metadataRoot
    for (source, destination) in expected where source != sagaOneCopy {
      #expect(!FileManager.default.fileExists(atPath: root.appending(path: source).path), "\(source)")
      #expect(FileManager.default.fileExists(atPath: root.appending(path: destination).path), "\(destination)")
      #expect(try scanned.index.issue(root: "main", path: destination) != nil)
      #expect(try scanned.index.issue(root: "main", path: source) == nil)
    }
    #expect(FileManager.default.fileExists(atPath: root.appending(path: sagaOneCopy).path))
    #expect(try scanned.library.scan(into: scanned.index).unchanged == 7)
  }

  @Test func queuesMovesIntoAnUnreachableRoot() throws {
    var scanned = try ScannedLibrary()
    scanned.library.configuration.contentRoots = [
      Longbox.ContentRoot(id: "main", path: "."),
      Longbox.ContentRoot(id: "archive", path: "/Volumes/LongboxSpecNeverMounted/Longbox"),
    ]
    scanned.library.configuration.publishersRoot = "archive"
    let moves = try scanned.library.organize(index: scanned.index, dryRun: false)

    let spider = try #require(moves.first { $0.issue.path == spiderMan })
    #expect(spider.outcome == .queue)
    #expect(spider.destination.root == "archive")
    let pending = try scanned.library.pendingChanges()
    // Everything with a publisher goes to the archive: both Saga 001s want one place, so one waits.
    #expect(pending.filter { $0.kind == .move }.count == 5)
    #expect(FileManager.default.fileExists(atPath: scanned.library.metadataRoot.appending(path: spiderMan).path))
    #expect(moves.first { $0.issue.path == broken }?.outcome == .move)
  }

  @Test func refusesWhenOrganizingIsOff() throws {
    var scanned = try ScannedLibrary()
    scanned.library.configuration.organize = false
    #expect(throws: LongboxError.organizingIsOff) {
      try scanned.library.organize(index: scanned.index, dryRun: true)
    }
  }

  @Test func namesTheFileAndSeriesFolderFromTheTemplate() throws {
    var issue = Longbox.IssueDetails(
      root: "main", path: "x.cbz", size: 0, modified: 0, fingerprint: "", format: "cbz", metadataSource: .comicInfo)
    issue.series = "The Sandman"
    issue.volume = 2
    issue.number = "1"
    issue.year = 1990
    let template = Longbox.Configuration.defaultFilenameTemplate
    #expect(Longbox.Organizer.filename(of: issue, template: template) == "Sandman, The v02 001 (1990)")
    #expect(Longbox.Organizer.seriesFolder(of: issue, template: template, firstYear: 1989) == "Sandman, The v02 (1989)")
  }
}

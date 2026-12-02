import Foundation
import Testing

@testable import LongboxKit

@Suite struct LibraryTests {
  @Test func opensAFolderWithALongboxFile() throws {
    let library = try Longbox.Library(at: Fixtures.url("library"))
    #expect(library.id == "0f6c8a52-3c1e-4d55-9a0b-6f1d2e3c4b5a")
    #expect(library.name == "library")
    #expect(library.configuration.publishers == ["DC Comics", "Image"])
  }

  @Test func refusesAFolderWithoutOne() throws {
    let folder = try Fixtures.temporaryFolder()
    #expect(throws: LongboxError.notALibrary(folder.path)) { try Longbox.Library(at: folder) }
  }

  @Test func namesItselfFromItsConfiguration() throws {
    let folder = try Fixtures.copy("configs/split")
    let library = try Longbox.Library(at: folder)
    #expect(library.name == "Split Library")
  }

  @Test func createsALibrary() throws {
    let folder = try Fixtures.temporaryFolder().appending(path: "Comics")
    let library = try Longbox.Library.create(at: folder)

    #expect(FileManager.default.fileExists(atPath: folder.appending(path: "_longbox.yml").path))
    #expect(FileManager.default.fileExists(atPath: folder.appending(path: "Inbox").path))
    #expect(FileManager.default.fileExists(atPath: folder.appending(path: "Publishers").path))
    #expect(library.id == library.id.lowercased())
    #expect(UUID(uuidString: library.id) != nil)
    #expect(library.configuration.created != nil)

    let reopened = try Longbox.Library(at: folder)
    #expect(reopened.id == library.id)
  }

  @Test func learnsPublishersFromExistingFolders() throws {
    let folder = try Fixtures.temporaryFolder()
    for publisher in ["Image", "DC Comics"] {
      try FileManager.default.createDirectory(
        at: folder.appending(path: "Publishers/\(publisher)"), withIntermediateDirectories: true)
    }
    let library = try Longbox.Library.create(at: folder)
    #expect(library.configuration.publishers == ["DC Comics", "Image"])
  }

  @Test func refusesToCreateOverALibrary() throws {
    let folder = try Fixtures.copy("library")
    #expect(throws: LongboxError.alreadyALibrary(folder.path)) { try Longbox.Library.create(at: folder) }
  }

  @Test func savingStampsUpdatedAndGivesAnID() throws {
    let folder = try Fixtures.copy("configs/minimal")
    var library = try Longbox.Library(at: folder)
    let before = library.configuration.updated
    try library.save()

    let reopened = try Longbox.Library(at: folder)
    #expect(reopened.configuration.updated! > before!)
    #expect(UUID(uuidString: reopened.id) != nil)
    #expect(reopened.configuration.id == library.id)
  }

  @Test func savingWritesVersionCreatedUpdatedAndIDButNoDefaults() throws {
    let folder = try Fixtures.copy("configs/bare")
    var library = try Longbox.Library(at: folder)
    try library.save()
    let yaml = try String(contentsOf: folder.appending(path: "_longbox.yml"), encoding: .utf8)
    for key in ["name:", "version: 1", "created:", "updated:", "id:"] {
      #expect(yaml.contains(key), "\(key)")
    }
    for key in ["organize", "content_roots", "filename_template", "publishers"] {
      #expect(!yaml.contains(key), "\(key)")
    }
  }

  @Test func idIsStableBeforeTheFirstSave() throws {
    let library = try Longbox.Library(at: Fixtures.url("configs/minimal"))
    #expect(library.id == library.id)
  }

  @Test func findsContentRoots() throws {
    let folder = try Fixtures.copy("configs/split")
    let library = try Longbox.Library(at: folder)

    let main = try library.contentRoot(id: "main")
    #expect(library.url(of: main).path == folder.path)
    #expect(library.isReachable(main))

    let archive = try library.contentRoot(id: "archive")
    #expect(library.url(of: archive).path == "/Volumes/Longbox Drive That Is Not Plugged In/Longbox")
    #expect(!library.isReachable(archive))

    #expect(throws: LongboxError.unknownContentRoot("attic")) { try library.contentRoot(id: "attic") }
  }

  @Test func resolvesRelativeRootPaths() throws {
    let folder = try Fixtures.copy("configs/minimal")
    var library = try Longbox.Library(at: folder)
    library.configuration.contentRoots = [Longbox.ContentRoot(id: "main", path: "../Elsewhere")]
    let main = try library.contentRoot(id: "main")
    #expect(library.url(of: main).path == folder.deletingLastPathComponent().appending(path: "Elsewhere").path)
  }
}

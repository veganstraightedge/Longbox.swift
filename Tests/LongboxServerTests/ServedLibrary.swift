import Foundation
import Hummingbird
import HummingbirdTesting
import LongboxKit
import OPDS

@testable import LongboxServer

/// The fixture library split over two content roots, `main` (the laptop: `Inbox/`, with the
/// large-pages comic added) and `archive` (the drive: `Publishers/`), scanned and served.
struct ServedLibrary {
  let folder: URL
  let library: Longbox.Library
  let index: Longbox.Index
  let server: OPDSServer

  init(pageSize: Int = 50) throws {
    folder = FileManager.default.temporaryDirectory.appending(path: "LongboxServerTests-\(UUID().uuidString)")
      .resolvingSymlinksInPath()
    let laptop = folder.appending(path: "laptop")
    let drive = folder.appending(path: "drive")
    let fixtures = Bundle.module.url(forResource: "Fixtures", withExtension: nil)!
    let fileManager = FileManager.default
    try fileManager.createDirectory(at: drive, withIntermediateDirectories: true)
    try fileManager.copyItem(at: fixtures.appending(path: "library"), to: laptop)
    try fileManager.moveItem(at: laptop.appending(path: "Publishers"), to: drive.appending(path: "Publishers"))
    try fileManager.copyItem(
      at: fixtures.appending(path: "comics/large-pages.cbz"), to: laptop.appending(path: "Inbox/large-pages.cbz"))

    var library = try Longbox.Library(at: laptop)
    library.configuration.contentRoots = [
      Longbox.ContentRoot(id: "main", path: "."), Longbox.ContentRoot(id: "archive", path: drive.path),
    ]
    library.configuration.publishersRoot = "archive"
    try library.save()
    self.library = library
    index = try Longbox.Index(at: folder.appending(path: "data/index.sqlite3"))
    try library.scan(into: index)
    server = OPDSServer(library: library, index: index, pageSize: pageSize)
  }

  /// The issue at `path` in content root `root`.
  func issue(_ path: String, root: String = "archive") throws -> Longbox.IssueDetails {
    guard let issue = try index.issue(root: root, path: path) else { throw LongboxError.notInLibrary(path) }
    return issue
  }

  /// Unplugs the drive.
  func unplugDrive() throws {
    try FileManager.default.moveItem(at: folder.appending(path: "drive"), to: folder.appending(path: "drive-away"))
  }

  /// The response to a request, through the Hummingbird application, in process.
  func response(
    _ uri: String, method: HTTPRequest.Method = .get, user: String? = nil, password: String? = nil,
    authorization: String? = nil
  ) async throws -> ServedResponse {
    let service = OPDSService(server: server, user: user, password: password, environment: [:])
    return try await service.application().test(.router) { client in
      var headers = HTTPFields()
      if let authorization { headers[.authorization] = authorization }
      return try await client.execute(uri: uri, method: method, headers: headers) { response in
        ServedResponse(
          status: Int(response.status.code), contentType: response.headers[.contentType],
          location: response.headers[.location], body: Data(response.body.readableBytesView))
      }
    }
  }

  /// The Atom feed at `uri`.
  func atom(_ uri: String) async throws -> OPDS.Feed {
    try OPDS.Feed(atom: try await response(uri).body)
  }

  /// The JSON feed at `uri`.
  func json(_ uri: String) async throws -> OPDS.Feed {
    try OPDS.Feed(json: try await response(uri).body)
  }
}

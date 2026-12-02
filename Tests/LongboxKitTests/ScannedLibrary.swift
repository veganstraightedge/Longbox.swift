import Foundation

@testable import LongboxKit

/// A copy of the fixture library, scanned into a new index.
struct ScannedLibrary {
  var library: Longbox.Library
  let index: Longbox.Index

  init() throws {
    library = try Longbox.Library(at: Fixtures.copy("library"))
    index = try Longbox.Index(at: Fixtures.temporaryFolder().appending(path: "index.sqlite3"))
    try library.scan(into: index)
  }

  /// The paths of the issues `query` finds, in order.
  func paths(_ query: String, readIssues: Set<Int64> = []) throws -> [String] {
    try index.search(Longbox.SearchQuery(query), readIssues: readIssues).map(\.path)
  }

  /// The indexed issue at `path` in the `main` root.
  func issue(_ path: String) throws -> Longbox.IssueDetails {
    guard let issue = try index.issue(root: "main", path: path) else { throw LongboxError.notInLibrary(path) }
    return issue
  }
}

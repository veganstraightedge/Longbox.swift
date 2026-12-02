import Foundation

@testable import LongboxKit

/// An actor that owns a library and its index, as the app's library store does, to check that
/// LongboxKit's async work can be called from one under strict concurrency.
actor LibraryActor {
  private let library: Longbox.Library
  private let index: Longbox.Index

  init(library: Longbox.Library, index: Longbox.Index) {
    self.library = library
    self.index = index
  }

  func scan() async throws -> Longbox.ScanReport {
    try await library.scan(into: index, covers: false, batchSize: 2) { _ in }
  }

  func download(
    _ ids: [String], from source: String, credentials: Longbox.Credentials, session: URLSession
  )
    async throws -> [Longbox.ImportResult]
  {
    try await library.download(itemIDs: ids, from: source, index: index, credentials: credentials, session: session)
  }

  func browse(_ source: String, credentials: Longbox.Credentials, session: URLSession) async throws -> Int {
    try await library.browse(sourceNamed: source, credentials: credentials, session: session).items.count
  }

  func issueCount() throws -> Int {
    try index.issues().count
  }
}

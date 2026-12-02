import Foundation
import Testing

@testable import LongboxKit

/// Two connections to one index, as the app's library and its OPDS server have.
@Suite struct IndexConcurrencyTests {
  private func issue(_ path: String) -> Longbox.IssueDetails {
    Longbox.IssueDetails(
      root: "main", path: path, size: 1, modified: 0, fingerprint: path, format: "cbz", metadataSource: .filename)
  }

  @Test func usesWriteAheadLoggingAndABusyTimeout() throws {
    let index = try Longbox.Index(at: Fixtures.temporaryFolder().appending(path: "index.sqlite3"))
    #expect(try index.database.rows("PRAGMA journal_mode").first?["journal_mode"] as? String == "wal")
    #expect(try index.database.rows("PRAGMA busy_timeout").first?["timeout"] as? Int64 == 5000)
  }

  @Test func readsWhileAnotherConnectionIsWriting() throws {
    let url = try Fixtures.temporaryFolder().appending(path: "index.sqlite3")
    let writer = try Longbox.Index(at: url)
    let reader = try Longbox.Index(at: url)
    try writer.save(issue("Inbox/One.cbz"))

    try writer.inTransaction {
      try writer.save(issue("Inbox/Two.cbz"))
      #expect(try reader.issues().map(\.path) == ["Inbox/One.cbz"])
    }
    #expect(try reader.issues().count == 2)
  }

  @Test func waitsForAnotherConnectionsCommitToWrite() async throws {
    let url = try Fixtures.temporaryFolder().appending(path: "index.sqlite3")
    let first = try Longbox.Index(at: url)
    _ = try Longbox.Index(at: url)

    let holding = Task.detached {
      let writer = try Longbox.Index(at: url)
      try writer.inTransaction {
        try writer.save(issue("Inbox/One.cbz"))
        Thread.sleep(forTimeInterval: 0.5)
      }
    }
    try await Task.sleep(for: .milliseconds(100))
    try first.save(issue("Inbox/Two.cbz"))
    try await holding.value
    #expect(try first.issues().count == 2)
  }
}

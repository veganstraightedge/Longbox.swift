import Foundation
import Testing

@testable import LongboxKit

@Suite struct SQLiteDatabaseTests {
  @Test func hasFTS5() throws {
    let database = try SQLiteDatabase(path: ":memory:")
    try database.execute("CREATE VIRTUAL TABLE notes USING fts5(body)")
    try database.execute("INSERT INTO notes (body) VALUES (?)", ["Two soldiers fall in love"])
    let rows = try database.rows("SELECT body FROM notes WHERE notes MATCH ?", ["soldier*"])
    #expect(rows.map { $0["body"] as? String } == ["Two soldiers fall in love"])
  }

  @Test func bindsAndReadsEachType() throws {
    let database = try SQLiteDatabase(path: ":memory:")
    try database.execute("CREATE TABLE things (name TEXT, count INTEGER, weight REAL, blank TEXT)")
    try database.execute("INSERT INTO things VALUES (?, ?, ?, ?)", ["Saga", 54, 1.5, nil])
    let row = try #require(try database.rows("SELECT * FROM things").first)
    #expect(row["name"] as? String == "Saga")
    #expect(row["count"] as? Int64 == 54)
    #expect(row["weight"] as? Double == 1.5)
    #expect(row["blank"] == nil)
    #expect(database.lastInsertedRowID == 1)
  }

  @Test func throwsOnBadSQL() throws {
    let database = try SQLiteDatabase(path: ":memory:")
    #expect(throws: SQLiteError.self) { try database.execute("NOT SQL") }
  }
}

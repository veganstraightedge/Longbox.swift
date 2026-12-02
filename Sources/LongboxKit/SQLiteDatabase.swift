//
// SQLiteDatabase.swift
// LongboxKit
//

import Foundation
import SQLite3

/// A small wrapper around the system SQLite: run statements with bound values, read rows.
final class SQLiteDatabase {
  /// A value bound to, or read from, a statement: `String`, `Int`, `Int64`, `Double`, `Bool` or nil.
  typealias Value = Any?

  /// A row read from a query, by column name, leaving out NULL columns.
  typealias Row = [String: Any]

  private var handle: OpaquePointer?

  /// Opens or creates the database at `path` (`:memory:` for a database in memory).
  init(path: String) throws {
    let flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX
    let result = sqlite3_open_v2(path, &handle, flags, nil)
    guard result == SQLITE_OK else {
      let error = SQLiteError(code: result, message: handle.map { String(cString: sqlite3_errmsg($0)) } ?? "")
      sqlite3_close(handle)
      throw error
    }
    // Wait up to 5 s for another connection's lock, rather than failing at once.
    sqlite3_busy_timeout(handle, 5000)
  }

  deinit {
    sqlite3_close(handle)
  }

  /// The rowid of the last row inserted.
  var lastInsertedRowID: Int64 { sqlite3_last_insert_rowid(handle) }

  /// Runs `sql`, which may be several statements when no values are bound.
  func execute(_ sql: String, _ values: [Value] = []) throws {
    if values.isEmpty {
      try check(sqlite3_exec(handle, sql, nil, nil, nil))
      return
    }
    let statement = try prepare(sql, values)
    defer { sqlite3_finalize(statement) }
    while try step(statement) {}
  }

  /// The rows `sql` returns.
  func rows(_ sql: String, _ values: [Value] = []) throws -> [Row] {
    let statement = try prepare(sql, values)
    defer { sqlite3_finalize(statement) }

    var rows: [Row] = []
    while try step(statement) {
      var row: Row = [:]
      for column in 0..<sqlite3_column_count(statement) {
        let name = String(cString: sqlite3_column_name(statement, column))
        switch sqlite3_column_type(statement, column) {
        case SQLITE_INTEGER: row[name] = sqlite3_column_int64(statement, column)
        case SQLITE_FLOAT: row[name] = sqlite3_column_double(statement, column)
        case SQLITE_TEXT: row[name] = String(cString: sqlite3_column_text(statement, column))
        default: break
        }
      }
      rows.append(row)
    }
    return rows
  }

  /// Runs `body` in a transaction, rolling back if it throws.
  func transaction<Result>(_ body: () throws -> Result) throws -> Result {
    try execute("BEGIN")
    do {
      let result = try body()
      try execute("COMMIT")
      return result
    } catch {
      try? execute("ROLLBACK")
      throw error
    }
  }

  // MARK: - Private

  private func prepare(_ sql: String, _ values: [Value]) throws -> OpaquePointer? {
    var statement: OpaquePointer?
    try check(sqlite3_prepare_v2(handle, sql, -1, &statement, nil))
    for (offset, value) in values.enumerated() {
      let index = Int32(offset + 1)
      let result: Int32
      switch value {
      case let text as String: result = sqlite3_bind_text(statement, index, text, -1, Self.transient)
      case let number as Int: result = sqlite3_bind_int64(statement, index, Int64(number))
      case let number as Int64: result = sqlite3_bind_int64(statement, index, number)
      case let number as Double: result = sqlite3_bind_double(statement, index, number)
      case let flag as Bool: result = sqlite3_bind_int64(statement, index, flag ? 1 : 0)
      default: result = sqlite3_bind_null(statement, index)
      }
      if result != SQLITE_OK {
        sqlite3_finalize(statement)
        try check(result)
      }
    }
    return statement
  }

  /// Steps `statement`: true while there's a row to read.
  private func step(_ statement: OpaquePointer?) throws -> Bool {
    let result = sqlite3_step(statement)
    if result == SQLITE_ROW { return true }
    if result == SQLITE_DONE { return false }
    try check(result)
    return false
  }

  private func check(_ result: Int32) throws {
    guard result != SQLITE_OK else { return }
    throw SQLiteError(code: result, message: String(cString: sqlite3_errmsg(handle)))
  }

  /// Tells SQLite to copy bound text, since Swift's string buffer doesn't outlive the call.
  private static let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
}

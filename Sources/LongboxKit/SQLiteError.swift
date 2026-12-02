//
// SQLiteError.swift
// LongboxKit
//

import Foundation

/// An error from SQLite, with its message.
public struct SQLiteError: Error, Equatable, LocalizedError {
  /// SQLite's result code.
  public var code: Int32

  /// SQLite's message.
  public var message: String

  public var errorDescription: String? { "SQLite error \(code): \(message)" }
}

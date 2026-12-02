//
// Fingerprint.swift
// LongboxKit
//

import CryptoKit
import Foundation

extension Longbox {
  /// A file's fingerprint: a quick identity for a comic that survives renames and moves.
  public enum Fingerprint {
    /// How many bytes are hashed from each end of a file.
    public static let chunkSize = 65_536

    /// The lowercase hex SHA-256 of the file's first and last 64 KiB, or of the whole file when it's
    /// no bigger than both together.
    public static func of(_ file: URL) throws -> String {
      let handle = try FileHandle(forReadingFrom: file)
      defer { try? handle.close() }

      let size = try handle.seekToEnd()
      try handle.seek(toOffset: 0)
      var hash = SHA256()
      if size <= UInt64(chunkSize * 2) {
        hash.update(data: try handle.readToEnd() ?? Data())
      } else {
        hash.update(data: try handle.read(upToCount: chunkSize) ?? Data())
        try handle.seek(toOffset: size - UInt64(chunkSize))
        hash.update(data: try handle.read(upToCount: chunkSize) ?? Data())
      }
      return hash.finalize().map { String(format: "%02x", $0) }.joined()
    }
  }
}

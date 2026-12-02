//
// OriginalsDisposal.swift
// LongboxKit
//

import Foundation

extension Longbox {
  /// Where the original of a comic converted to `.cbz` goes.
  public enum OriginalsDisposal: Equatable, Sendable {
    /// The Trash, or the fallback folder where there's no Trash.
    case trash(fallback: URL)
    /// A folder, such as `_longbox/originals/`.
    case folder(URL)

    /// Moves `file` out of the way.
    func dispose(of file: URL) throws {
      switch self {
      case .trash(let fallback):
        do {
          try FileManager.default.trashItem(at: file, resultingItemURL: nil)
        } catch {
          try Self.folder(fallback).dispose(of: file)
        }
      case .folder(let folder):
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var destination = folder.appending(path: file.lastPathComponent)
        var copy = 2
        while FileManager.default.fileExists(atPath: destination.path) {
          let base = file.deletingPathExtension().lastPathComponent
          destination = folder.appending(path: "\(base) \(copy).\(file.pathExtension)")
          copy += 1
        }
        try FileManager.default.moveItem(at: file, to: destination)
      }
    }
  }
}

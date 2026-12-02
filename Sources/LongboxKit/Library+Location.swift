//
// Library+Location.swift
// LongboxKit
//

import Foundation

extension Longbox.Library {
  /// The content root `file` is in, and its `/`-separated path there, or nil when it's in none.
  ///
  /// When content roots are nested, the innermost one wins.
  public func location(of file: URL) -> (root: Longbox.ContentRoot, path: String)? {
    let components = file.standardizedFileURL.resolvingSymlinksInPath().pathComponents
    var best: (root: Longbox.ContentRoot, path: String, depth: Int)?
    for root in configuration.contentRoots {
      let rootComponents = url(of: root).resolvingSymlinksInPath().pathComponents
      guard components.count > rootComponents.count, Array(components.prefix(rootComponents.count)) == rootComponents
      else { continue }
      if best == nil || rootComponents.count > best!.depth {
        let path = components.dropFirst(rootComponents.count).joined(separator: "/")
        best = (root, path, rootComponents.count)
      }
    }
    return best.map { ($0.root, $0.path) }
  }

  /// The issue at `file`, from `index`, or read from the file when the index doesn't have it yet.
  ///
  /// - Throws: ``LongboxError/notInLibrary(_:)`` when the file isn't in a content root.
  public func issue(atFile file: URL, index: Longbox.Index) throws -> Longbox.IssueDetails {
    guard let location = location(of: file) else { throw LongboxError.notInLibrary(file.path) }
    if let issue = try index.issue(root: location.root.id, path: location.path) { return issue }
    return try Longbox.IssueDetails.read(
      file, root: location.root.id, path: location.path, cleaner: configuration.filenameCleaner)
  }

  /// The file of `issue`, in its content root.
  public func url(of issue: Longbox.IssueDetails) throws -> URL {
    url(of: try contentRoot(id: issue.root)).appending(path: issue.path)
  }
}

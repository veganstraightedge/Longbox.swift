//
// Library+Organize.swift
// LongboxKit
//

import Foundation

extension Longbox.Library {
  /// Moves every issue in `index` that isn't where organizing puts it, or with `dryRun`, only says
  /// what would move.
  ///
  /// Issues with no series stay put. A destination that's taken is skipped, never overwritten. A
  /// move into an unreachable content root is queued as a pending move.
  ///
  /// - Throws: ``LongboxError/organizingIsOff`` when the library's `organize` setting is off.
  @discardableResult
  public func organize(index: Longbox.Index, dryRun: Bool) throws -> [Longbox.OrganizerMove] {
    guard configuration.organize else { throw LongboxError.organizingIsOff }
    let issues = try index.issues()
    let firstYears = Self.firstYears(of: issues)
    let learning = Longbox.PublisherLearning(issues: issues, configuration: configuration)
    var taken: Set<String> = []
    var moves: [Longbox.OrganizerMove] = []

    for issue in Longbox.Index.sorted(issues) {
      let firstYear = firstYears[Self.seriesKey(issue)] ?? nil
      var placed = issue
      placed.publisher = learning.publisher(for: issue, firstYear: firstYear)
      guard
        let destination = Longbox.Organizer.destination(of: placed, configuration: configuration, firstYear: firstYear),
        let destinationRoot = destination.root, let destinationPath = destination.path,
        destinationRoot != issue.root || destinationPath != issue.path
      else { continue }

      let outcome = try outcome(
        moving: issue, to: destinationRoot, path: destinationPath, taken: taken, index: index)
      taken.insert("\(destinationRoot):\(destinationPath)")
      moves.append(Longbox.OrganizerMove(issue: issue, destination: destination, outcome: outcome))

      guard !dryRun else { continue }
      switch outcome {
      case .move: try move(issue, toRoot: destinationRoot, path: destinationPath, index: index)
      case .queue: try queueMove(of: issue, to: destination)
      case .destinationExists, .sourceUnreachable: break
      }
    }
    return moves
  }

  /// Moves the file of `issue` to `path` in content root `root`, updates `index` and the paths stored
  /// in Lists, favorites and progress, and removes the folders the move left empty.
  func move(_ issue: Longbox.IssueDetails, toRoot root: String, path: String, index: Longbox.Index) throws {
    let source = try url(of: issue)
    let destination = url(of: try contentRoot(id: root)).appending(path: path)
    try FileManager.default.createDirectory(
      at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
    try FileManager.default.moveItem(at: source, to: destination)

    var moved = issue
    moved.id = nil
    moved.root = root
    moved.path = path
    let values = try destination.resourceValues(forKeys: [.contentModificationDateKey])
    moved.modified = values.contentModificationDate?.timeIntervalSince1970 ?? issue.modified
    try index.remove(root: issue.root, path: issue.path)
    try index.save(moved)
    removeFoldersLeftEmpty(from: source.deletingLastPathComponent(), in: url(of: try contentRoot(id: issue.root)))
    try updateStoredPaths(from: issue, to: moved)
  }

  // MARK: - Private

  private func outcome(
    moving issue: Longbox.IssueDetails, to root: String, path: String, taken: Set<String>, index: Longbox.Index
  ) throws -> Longbox.OrganizerOutcome {
    guard isReachable(try contentRoot(id: issue.root)) else { return .sourceUnreachable }
    let destinationRoot = try contentRoot(id: root)
    let indexed = try index.issue(root: root, path: path)
    if taken.contains("\(root):\(path)") || indexed != nil { return .destinationExists }
    guard isReachable(destinationRoot) else { return .queue }
    let file = url(of: destinationRoot).appending(path: path)
    return FileManager.default.fileExists(atPath: file.path) ? .destinationExists : .move
  }

  /// The earliest year of the issues in each series and volume.
  private static func firstYears(of issues: [Longbox.IssueDetails]) -> [String: Int?] {
    var years: [String: Int?] = [:]
    for issue in issues {
      let key = seriesKey(issue)
      let known = years[key] ?? nil
      years[key] = [known, issue.year].compactMap { $0 }.min()
    }
    return years
  }

  private static func seriesKey(_ issue: Longbox.IssueDetails) -> String {
    "\(issue.series ?? "")\u{1F}\(issue.volume.map(String.init) ?? "")"
  }
}

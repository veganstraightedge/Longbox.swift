import ComicBook
import Foundation
import Testing

@testable import LongboxKit

@Suite struct PendingApplyTests {
  private let sagaOne = "Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz"
  private let sandman = "Publishers/DC Comics/Sandman, The v02 (1989)/Sandman, The v02 001 (1989).cbz"

  private func apply(_ scanned: ScannedLibrary) throws -> Longbox.PendingReport {
    try scanned.library.applyPendingChanges(
      index: scanned.index, originals: .folder(scanned.library.stateFolder.appending(path: "originals")))
  }

  @Test func appliesAnEdit() throws {
    let scanned = try ScannedLibrary()
    try scanned.library.queueEdit(of: scanned.issue(sandman), changes: ["Title": "Sleep of the Just"])
    let report = try apply(scanned)

    #expect(report.applied.count == 1)
    #expect(try scanned.library.pendingChanges().isEmpty)
    let file = scanned.library.metadataRoot.appending(path: sandman)
    #expect(try ComicBook(path: file.path).info()?.title == "Sleep of the Just")
    let indexed = try scanned.issue(sandman)
    #expect(indexed.title == "Sleep of the Just")
    #expect(indexed.metadataSource == .comicInfo)
  }

  @Test func appliesAMove() throws {
    let scanned = try ScannedLibrary()
    try scanned.library.queueMove(
      of: scanned.issue(sandman), to: Longbox.IssueReference(root: "main", path: "Publishers/DC Comics/Sandman 001.cbz"))
    let report = try apply(scanned)

    #expect(report.applied.count == 1)
    #expect(
      FileManager.default.fileExists(
        atPath: scanned.library.metadataRoot.appending(path: "Publishers/DC Comics/Sandman 001.cbz").path))
    #expect(try scanned.index.issue(root: "main", path: "Publishers/DC Comics/Sandman 001.cbz") != nil)
  }

  @Test func waitsForAnUnreachableRoot() throws {
    var scanned = try ScannedLibrary()
    scanned.library.configuration.contentRoots.append(
      Longbox.ContentRoot(id: "archive", path: "/Volumes/LongboxSpecNeverMounted/Longbox"))
    try scanned.library.queueMove(
      of: scanned.issue(sandman), to: Longbox.IssueReference(root: "archive", path: "Publishers/Sandman.cbz"))
    let report = try apply(scanned)
    #expect(report.waiting.count == 1)
    #expect(try scanned.library.pendingChanges().count == 1)
  }

  @Test func keepsAConflictWhenTheFileChanged() throws {
    let scanned = try ScannedLibrary()
    let saga = try scanned.issue(sagaOne)
    try scanned.library.queueEdit(of: saga, changes: ["Title": "Mine"])
    let file = scanned.library.metadataRoot.appending(path: sagaOne)
    _ = try Longbox.ComicInfoWriter.write(["Title": "Theirs"], to: file, originals: .folder(file))
    try scanned.library.scan(into: scanned.index)

    let report = try apply(scanned)
    #expect(report.conflicts.map(\.problem) == [.changedSinceQueued])
    #expect(try scanned.library.pendingChanges().count == 1)
    #expect(try ComicBook(path: file.path).info()?.title == "Theirs")
  }

  @Test func appliesAConflictedChangeWhenForced() throws {
    let scanned = try ScannedLibrary()
    let saga = try scanned.issue(sagaOne)
    try scanned.library.queueEdit(of: saga, changes: ["Title": "Mine"])
    let file = scanned.library.metadataRoot.appending(path: sagaOne)
    _ = try Longbox.ComicInfoWriter.write(["Title": "Theirs"], to: file, originals: .folder(file))
    try scanned.library.scan(into: scanned.index)
    let change = try #require(try scanned.library.pendingChanges().first)

    let report = try scanned.library.applyPendingChange(
      change, index: scanned.index, originals: .folder(scanned.library.stateFolder.appending(path: "originals")),
      force: true)
    #expect(report.applied == [change])
    #expect(try scanned.library.pendingChanges().isEmpty)
    #expect(try ComicBook(path: file.path).info()?.title == "Mine")
  }

  @Test func neverForcesOverATakenDestination() throws {
    let scanned = try ScannedLibrary()
    try scanned.library.queueMove(of: scanned.issue(sandman), to: Longbox.IssueReference(root: "main", path: sagaOne))
    let change = try #require(try scanned.library.pendingChanges().first)
    let report = try scanned.library.applyPendingChange(change, index: scanned.index, force: true)
    #expect(report.conflicts.map(\.problem) == [.destinationExists])
  }

  @Test func keepsAConflictWhenTheDestinationIsTaken() throws {
    let scanned = try ScannedLibrary()
    try scanned.library.queueMove(of: scanned.issue(sandman), to: Longbox.IssueReference(root: "main", path: sagaOne))
    let report = try apply(scanned)
    #expect(report.conflicts.map(\.problem) == [.destinationExists])
  }

  @Test func keepsAConflictWhenTheIssueIsMissing() throws {
    let scanned = try ScannedLibrary()
    let reference = Longbox.IssueReference(root: "main", path: "Inbox/Gone.cbz", size: 1, fingerprint: "gone")
    try scanned.library.save(Longbox.PendingChange(reference: reference, kind: .edit, changes: ["Title": "X"]))
    let report = try apply(scanned)
    #expect(report.conflicts.map(\.problem) == [.missing])
  }
}

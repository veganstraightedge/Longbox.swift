import Foundation
import Testing

@testable import LongboxKit

@Suite struct PendingChangeTests {
  private let sagaOne = "Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz"
  private let sandman = "Publishers/DC Comics/Sandman, The v02 (1989)/Sandman, The v02 001 (1989).cbz"

  @Test func queuesAnEdit() throws {
    let scanned = try ScannedLibrary()
    let saga = try scanned.issue(sagaOne)
    try scanned.library.queueEdit(of: saga, changes: ["Title": "The Will"])

    let pending = try scanned.library.pendingChanges()
    #expect(pending.count == 1)
    #expect(pending[0].kind == .edit)
    #expect(pending[0].reference == saga.reference)
    #expect(pending[0].changes == ["Title": "The Will"])
    #expect(pending[0].created != nil)
    let file = scanned.library.stateFolder.appending(path: "pending/\(pending[0].id).yml")
    #expect(FileManager.default.fileExists(atPath: file.path))
  }

  @Test func mergesASecondEditOfTheSameIssue() throws {
    let scanned = try ScannedLibrary()
    let saga = try scanned.issue(sagaOne)
    try scanned.library.queueEdit(of: saga, changes: ["Title": "The Will", "Number": "1"])
    try scanned.library.queueEdit(of: saga, changes: ["Title": "Chapter One", "Summary": ""])
    let pending = try scanned.library.pendingChanges()
    #expect(pending.count == 1)
    #expect(pending[0].changes == ["Title": "Chapter One", "Number": "1", "Summary": ""])
  }

  @Test func replacesTheDestinationOfASecondMove() throws {
    let scanned = try ScannedLibrary()
    let saga = try scanned.issue(sagaOne)
    try scanned.library.queueMove(of: saga, to: Longbox.IssueReference(root: "archive", path: "A.cbz"))
    try scanned.library.queueMove(of: saga, to: Longbox.IssueReference(root: "archive", path: "B.cbz"))
    try scanned.library.queueEdit(of: saga, changes: ["Title": "X"])
    let pending = try scanned.library.pendingChanges()
    #expect(Set(pending.map(\.kind)) == [.move, .edit])
    #expect(pending.count == 2)
    #expect(pending.first { $0.kind == .move }?.destination?.path == "B.cbz")
  }

  @Test func keepsDifferentIssuesApart() throws {
    let scanned = try ScannedLibrary()
    try scanned.library.queueEdit(of: scanned.issue(sagaOne), changes: ["Title": "X"])
    try scanned.library.queueEdit(of: scanned.issue(sandman), changes: ["Title": "Y"])
    #expect(try scanned.library.pendingChanges().count == 2)
  }

  @Test func writesTheSpecFormat() throws {
    let scanned = try ScannedLibrary()
    let saga = try scanned.issue(sagaOne)
    try scanned.library.queueEdit(of: saga, changes: ["Series": "Saga", "Number": "1"])
    try scanned.library.queueMove(of: saga, to: Longbox.IssueReference(root: "archive", path: "Publishers/Saga.cbz"))
    let pending = try scanned.library.pendingChanges()
    let edit = try String(
      contentsOf: scanned.library.stateFolder.appending(path: "pending/\(pending.first { $0.kind == .edit }!.id).yml"),
      encoding: .utf8)
    #expect(edit.hasPrefix("---\ncreated: '"))
    #expect(edit.contains("\nref:\n  root: main\n"))
    #expect(edit.contains("\nkind: edit\nchanges:\n  Number: '1'\n  Series: Saga\n"))
    let move = try String(
      contentsOf: scanned.library.stateFolder.appending(path: "pending/\(pending.first { $0.kind == .move }!.id).yml"),
      encoding: .utf8)
    #expect(move.contains("\nkind: move\ndestination:\n  root: archive\n  path: Publishers/Saga.cbz\n"))
  }

  @Test func showsAnEditInTheIndexStraightAway() throws {
    let scanned = try ScannedLibrary()
    let saga = try scanned.issue(sagaOne)
    try scanned.library.queueEdit(
      of: saga, changes: ["Title": "The Will", "Volume": "2", "Summary": ""], index: scanned.index)
    let updated = try scanned.issue(sagaOne)
    #expect(updated.title == "The Will")
    #expect(updated.volume == 2)
    #expect(updated.summary == nil)
  }
}

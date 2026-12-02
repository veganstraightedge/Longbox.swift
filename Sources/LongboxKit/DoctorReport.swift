//
// DoctorReport.swift
// LongboxKit
//

extension Longbox {
  /// What's wrong in a library.
  public struct DoctorReport: Equatable, Sendable {
    /// Groups of issues with the same fingerprint and size: copies of one file.
    public var duplicates: [[IssueDetails]] = []
    /// Issues with no `ComicInfo.xml`, whose details come from their names.
    public var missingMetadata: [IssueDetails] = []
    /// Issues whose archives can't be opened.
    public var unreadable: [IssueDetails] = []
    /// Issues that aren't `.cbz` files.
    public var notCBZ: [IssueDetails] = []
    /// Content roots that weren't reachable, whose archives weren't opened.
    public var unreachableRoots: [String] = []

    public init() {}
  }
}

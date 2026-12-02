//
// ComicRackExport.swift
// LongboxKit
//

extension Longbox {
  /// How many books a List wrote to a ComicRack reading list, and how many missing items it left out.
  public struct ComicRackExport: Equatable, Sendable {
    public var written: Int
    public var leftOut: Int

    public init(written: Int, leftOut: Int) {
      self.written = written
      self.leftOut = leftOut
    }
  }
}

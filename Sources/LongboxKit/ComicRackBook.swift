//
// ComicRackBook.swift
// LongboxKit
//

extension Longbox {
  /// A book of a ComicRack reading list.
  public struct ComicRackBook: Equatable, Sendable, CustomStringConvertible {
    public var series: String
    public var number: String
    /// The year the series began, as Comic Vine names volumes.
    public var volume: Int?
    /// The issue's cover year.
    public var year: Int?
    /// Its ids in the online databases, from its `Database` elements.
    public var identifiers: MetadataIdentifiers

    public init(series: String, number: String, volume: Int?, year: Int?, identifiers: MetadataIdentifiers) {
      self.series = series
      self.number = number
      self.volume = volume
      self.year = year
      self.identifiers = identifiers
    }

    /// "Series #Number (Year)".
    public var description: String {
      "\(series) #\(number)" + (year.map { " (\($0))" } ?? "")
    }
  }
}

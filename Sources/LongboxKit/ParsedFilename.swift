//
// ParsedFilename.swift
// LongboxKit
//

extension Longbox {
  /// What a comic's file name says about it.
  public struct ParsedFilename: Equatable, Sendable {
    /// The series, as written in the name, such as `Sandman, The`.
    public var series: String?

    /// The issue number without leading zeros, such as `1` for `001`.
    public var number: String?

    /// The volume, from `v02`.
    public var volume: Int?

    /// The year, from `(1989)`.
    public var year: Int?

    /// The publisher, from `[DC Comics]`.
    public var publisher: String?

    /// The tags, from `@Adult`, without the `@`.
    public var tags: [String]

    public init(
      series: String? = nil, number: String? = nil, volume: Int? = nil, year: Int? = nil, publisher: String? = nil,
      tags: [String] = []
    ) {
      self.series = series
      self.number = number
      self.volume = volume
      self.year = year
      self.publisher = publisher
      self.tags = tags
    }
  }
}

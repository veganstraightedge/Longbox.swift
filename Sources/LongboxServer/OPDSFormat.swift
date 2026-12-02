//
// OPDSFormat.swift
// LongboxServer
//

/// The two forms an OPDS catalog is served in.
public enum OPDSFormat: Sendable {
  /// OPDS 1.2, Atom XML, under `/opds`.
  case atom
  /// OPDS 2.0, JSON, under `/opds/v2`.
  case json
}

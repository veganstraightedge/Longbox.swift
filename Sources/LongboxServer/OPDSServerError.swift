//
// OPDSServerError.swift
// LongboxServer
//

import Foundation

/// The errors the OPDS server answers with a 404.
public enum OPDSServerError: Error, Equatable, LocalizedError {
  /// No indexed issue has this fingerprint.
  case noIssue(String)

  public var errorDescription: String? {
    switch self {
    case .noIssue(let fingerprint): "No issue \(fingerprint)"
    }
  }
}

//
// OPDSResponse.swift
// LongboxServer
//

import Foundation

/// What the OPDS server answers a request with.
public struct OPDSResponse: Sendable {
  /// The body: bytes in memory, or a file to send a chunk at a time.
  public enum Body: Sendable {
    case data(Data)
    case file(URL, size: Int)
  }

  public var status: Int
  /// Header names and values, names lowercase.
  public var headers: [(String, String)]
  public var body: Body

  public init(status: Int, headers: [(String, String)] = [], body: Body = .data(Data())) {
    self.status = status
    self.headers = headers
    self.body = body
  }

  /// A `text/plain` response.
  static func text(_ text: String, status: Int) -> OPDSResponse {
    OPDSResponse(status: status, headers: [("content-type", "text/plain")], body: .data(Data(text.utf8)))
  }

  static let notFound = text("Not found", status: 404)

  /// A value of a header, by its lowercase name.
  public func header(_ name: String) -> String? {
    headers.first { $0.0 == name }?.1
  }
}

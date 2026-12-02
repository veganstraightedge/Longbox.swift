import Foundation

/// What the server answered a test request with.
struct ServedResponse: Sendable {
  var status: Int
  var contentType: String?
  var location: String?
  var body: Data

  var text: String { String(decoding: body, as: UTF8.self) }
}

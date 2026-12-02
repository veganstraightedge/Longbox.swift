//
// OPDSResponder.swift
// LongboxServer
//

import Foundation
import Hummingbird

/// Answers HTTP requests with the OPDS server, behind HTTP Basic auth when there's a user and password.
struct OPDSResponder: HTTPResponder {
  typealias Context = BasicRequestContext

  /// How much of a file is sent at a time, so a big comic isn't read into memory.
  static let chunkSize = 1_048_576

  let server: OPDSServer
  let user: String?
  let password: String?

  func respond(to request: Request, context: Context) async throws -> Response {
    if let user, let password, !Self.isAuthorized(request, user: user, password: password) {
      var headers = HTTPFields()
      headers[.wwwAuthenticate] = "Basic realm=\"Longbox\""
      headers[.contentType] = "text/plain"
      return Response(
        status: .unauthorized, headers: headers, body: ResponseBody(byteBuffer: ByteBuffer(string: "Unauthorized")))
    }

    let method = request.method.rawValue
    let answer = server.respond(method: method, path: request.uri.path, query: request.uri.query ?? "")
    var headers = HTTPFields()
    for (name, value) in answer.headers {
      switch name {
      case "content-disposition": headers[.contentDisposition] = value
      case "content-length": headers[.contentLength] = value
      case "content-type": headers[.contentType] = value
      case "location": headers[.location] = value
      default: continue
      }
    }
    let status = HTTPResponse.Status(code: answer.status)
    guard method != "HEAD" else { return Response(status: status, headers: headers) }

    switch answer.body {
    case .data(let data):
      return Response(status: status, headers: headers, body: ResponseBody(byteBuffer: ByteBuffer(bytes: data)))
    case .file(let url, let size):
      let body = ResponseBody(contentLength: size) { writer in
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        while let chunk = try handle.read(upToCount: Self.chunkSize), !chunk.isEmpty {
          try await writer.write(ByteBuffer(bytes: chunk))
        }
        try await writer.finish(nil)
      }
      return Response(status: status, headers: headers, body: body)
    }
  }

  /// Whether the request's Basic credentials are `user` and `password`, compared in constant time.
  private static func isAuthorized(_ request: Request, user: String, password: String) -> Bool {
    guard let header = request.headers[.authorization], header.lowercased().hasPrefix("basic "),
      let decoded = Data(base64Encoded: String(header.dropFirst(6)).trimmingCharacters(in: .whitespaces)),
      let credentials = String(data: decoded, encoding: .utf8), let colon = credentials.firstIndex(of: ":")
    else { return false }
    let givenUser = String(credentials[..<colon])
    let givenPassword = String(credentials[credentials.index(after: colon)...])
    return isEqualInConstantTime(givenUser, user) && isEqualInConstantTime(givenPassword, password)
  }

  private static func isEqualInConstantTime(_ first: String, _ second: String) -> Bool {
    let firstBytes = Array(first.utf8)
    let secondBytes = Array(second.utf8)
    guard firstBytes.count == secondBytes.count else { return false }
    var difference: UInt8 = 0
    for (a, b) in zip(firstBytes, secondBytes) { difference |= a ^ b }
    return difference == 0
  }
}

import Foundation

@testable import LongboxKit

/// Answers requests with the saved OPDS feed and comic in `Fixtures/opds-catalog/`, as a LANraragi
/// catalog would, so no test touches the network.
///
/// `public.example` answers anyone; `private.example` only the user `reader` with the password
/// `secret`. A request without Longbox's User-Agent is refused as forbidden.
final class CatalogURLProtocol: URLProtocol, @unchecked Sendable {
  static let archive = "fa74bc15e7dd2b6ec0dc2e10cc7cd4942867318a"

  /// A URL session whose requests are all answered here.
  static var session: URLSession {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [CatalogURLProtocol.self]
    return URLSession(configuration: configuration)
  }

  override class func canInit(with request: URLRequest) -> Bool { true }

  override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

  override func startLoading() {
    guard let url = request.url, let host = url.host() else { return answer(status: 400) }
    guard request.value(forHTTPHeaderField: "User-Agent") == Longbox.userAgent else { return answer(status: 403) }
    let authorization = "Basic " + Data("reader:secret".utf8).base64EncodedString()
    if host == "private.example", request.value(forHTTPHeaderField: "Authorization") != authorization {
      return answer(status: 401)
    }

    switch url.path() {
    case "/api/opds":
      answer(
        file: "lanraragi-page-2.xml", type: "application/atom+xml;profile=opds-catalog;kind=acquisition", url: url)
    case "/api/archives/\(Self.archive)/download":
      answer(file: "simple.cbz", type: "application/x-cbz", url: url)
    case "/api/archives/\(Self.archive)/thumbnail":
      answer(file: "thumbnail.png", type: "image/png", url: url)
    default:
      answer(status: 404)
    }
  }

  override func stopLoading() {}

  private func answer(file: String, type: String, url: URL) {
    guard let body = try? Data(contentsOf: Fixtures.url("opds-catalog/\(file)")) else { return answer(status: 404) }
    let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": type])!
    client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
    client?.urlProtocol(self, didLoad: body)
    client?.urlProtocolDidFinishLoading(self)
  }

  private func answer(status: Int) {
    let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: "HTTP/1.1", headerFields: [:])!
    client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
    client?.urlProtocolDidFinishLoading(self)
  }
}

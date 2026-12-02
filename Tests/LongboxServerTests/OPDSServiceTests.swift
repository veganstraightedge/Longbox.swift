import Foundation
import LongboxKit
import Testing

@testable import LongboxServer

@Suite struct OPDSServiceTests {
  @Test func listensOnTheLoopbackAt8080ByDefault() throws {
    let service = OPDSService(server: try ServedLibrary().server, environment: [:])
    #expect(service.bind == "127.0.0.1")
    #expect(service.port == 8080)
    #expect(service.url == "http://127.0.0.1:8080/opds")
    #expect(!service.requiresAuthentication)
  }

  @Test func takesItsUserAndPasswordFromTheEnvironment() throws {
    let service = OPDSService(
      server: try ServedLibrary().server, environment: ["LONGBOX_USER": "reader", "LONGBOX_PASSWORD": "secret"])
    #expect(service.user == "reader")
    #expect(service.password == "secret")
    #expect(service.requiresAuthentication)
  }

  @Test func prefersTheOnesGiven() throws {
    let service = OPDSService(
      server: try ServedLibrary().server, bind: "0.0.0.0", port: 9090, user: "me", password: "pw",
      environment: ["LONGBOX_USER": "reader", "LONGBOX_PASSWORD": "secret"])
    #expect(service.url == "http://0.0.0.0:9090/opds")
    #expect(service.user == "me")
  }
}

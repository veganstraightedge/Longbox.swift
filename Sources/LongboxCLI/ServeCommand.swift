//
// ServeCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit
import LongboxServer

struct ServeCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "serve",
    abstract: "Serve the library as OPDS 1.2 (/opds) and 2.0 (/opds/v2), with Page Streaming."
  )

  @OptionGroup var options: LibraryOptions

  @Option(help: "The address to listen on (default 127.0.0.1; 0.0.0.0 for the LAN).")
  var bind: String?

  @Option(help: "The port to listen on (default 8080).")
  var port: Int?

  @Option(help: "Ask for HTTP Basic auth with this user (or LONGBOX_USER).")
  var user: String?

  @Option(help: "and this password (or LONGBOX_PASSWORD).")
  var password: String?

  func run() async throws {
    let library = try options.open()
    let index = try options.index(of: library)
    let service = OPDSService(
      server: OPDSServer(library: library, index: index), bind: bind, port: port, user: user, password: password)

    try library.scan(into: index)
    print("Serving \(library.name) at \(service.url)\(service.requiresAuthentication ? " (HTTP Basic auth)" : "")")
    try await service.run()
  }
}

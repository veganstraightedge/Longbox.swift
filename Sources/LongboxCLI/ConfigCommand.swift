//
// ConfigCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct ConfigCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "config",
    abstract: "Show _longbox.yml or one of its keys, or add or remove values.",
    discussion: """
      longbox config                                  show the whole file
      longbox config publishers                       show a key
      longbox config tags add "(digital)" "[retail]"  add to publishers, tags or exceptions
      longbox config tags remove "(digital)"          remove from them
      longbox config publisher_aliases add "DC Comics" DC
      longbox config publisher_aliases remove DC
      """
  )

  @OptionGroup var options: LibraryOptions

  @Argument(help: "The key.")
  var key: String?

  @Argument(help: "add or remove.")
  var action: String?

  @Argument(help: "The values.")
  var values: [String] = []

  func run() throws {
    var library = try options.open()
    guard let key else {
      print(try library.configuration.yaml(), terminator: "")
      return
    }
    guard let action else {
      guard let lines = library.configuration.lines(forKey: key) else { throw ValidationError("Unknown key \(key)") }
      lines.forEach { print($0) }
      return
    }

    if key == "publisher_aliases" {
      try editAliases(of: &library, action: action)
    } else {
      guard let list = Longbox.ConfigurationList(rawValue: key) else {
        throw ValidationError("\(key) can't be added to or removed from")
      }
      guard !values.isEmpty else { throw ValidationError("No values given") }
      switch action {
      case "add": library.configuration.add(values, to: list).forEach { print("Added \($0)") }
      case "remove": library.configuration.remove(values, from: list).forEach { print("Removed \($0)") }
      default: throw ValidationError("Unknown action \(action): use add or remove")
      }
    }
    try library.save()
  }

  private func editAliases(of library: inout Longbox.Library, action: String) throws {
    switch action {
    case "add":
      guard values.count == 2 else { throw ValidationError("Usage: config publisher_aliases add CANONICAL ALIAS") }
      try library.configuration.addPublisherAlias(values[1], for: values[0])
      print("Added alias \(values[1]) for \(values[0])")
    case "remove":
      guard values.count == 1 else { throw ValidationError("Usage: config publisher_aliases remove ALIAS") }
      guard let canonical = library.configuration.removePublisherAlias(values[0]) else {
        throw ValidationError("No alias \(values[0])")
      }
      print("Removed alias \(values[0]) from \(canonical)")
    default:
      throw ValidationError("Unknown action \(action): use add or remove")
    }
  }
}

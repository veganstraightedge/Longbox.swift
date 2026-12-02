import Foundation

/// The fixture files and folders in `Fixtures/`, and copies of them for tests that change them.
enum Fixtures {
  /// The fixture at `path` inside `Fixtures/`.
  static func url(_ path: String) -> URL {
    Bundle.module.url(forResource: "Fixtures", withExtension: nil)!.appending(path: path)
  }

  /// A copy of the fixture at `path` in a new temporary folder, for a test to change.
  static func copy(_ path: String) throws -> URL {
    let folder = try temporaryFolder()
    let destination = folder.appending(path: url(path).lastPathComponent)
    try FileManager.default.copyItem(at: url(path), to: destination)
    return destination
  }

  /// A new, empty temporary folder.
  static func temporaryFolder() throws -> URL {
    let folder = FileManager.default.temporaryDirectory
      .appending(path: "LongboxKitTests-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder.resolvingSymlinksInPath()
  }
}

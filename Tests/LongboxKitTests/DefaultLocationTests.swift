import Foundation
import Testing

@testable import LongboxKit

@Suite struct DefaultLocationTests {
  @Test func prefersTheCurrentFolderWhenItIsALibrary() {
    let library = Fixtures.url("library")
    let location = Longbox.Library.defaultLocation(
      currentDirectory: library, environment: ["LONGBOX_LIBRARY": "/elsewhere", "HOME": "/Users/reader"])
    #expect(location.path == library.path)
  }

  @Test func thenTheEnvironment() throws {
    let location = Longbox.Library.defaultLocation(
      currentDirectory: try Fixtures.temporaryFolder(),
      environment: ["LONGBOX_LIBRARY": "/elsewhere", "HOME": "/Users/reader"])
    #expect(location.path == "/elsewhere")
  }

  @Test func thenTheMoviesFolder() throws {
    let location = Longbox.Library.defaultLocation(
      currentDirectory: try Fixtures.temporaryFolder(), environment: ["HOME": "/Users/reader"])
    #expect(location.path == "/Users/reader/Movies/Longbox")
  }
}

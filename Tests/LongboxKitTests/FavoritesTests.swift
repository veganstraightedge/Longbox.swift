import Foundation
import Testing

@testable import LongboxKit

@Suite struct FavoritesTests {
  private let sagaOne = "Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz"

  @Test func hasNoneAtFirst() throws {
    #expect(try ScannedLibrary().library.favorites().isEmpty)
  }

  @Test func addsAndRemovesAFavorite() throws {
    let scanned = try ScannedLibrary()
    let saga = try scanned.issue(sagaOne)
    try scanned.library.setFavorite(saga, true)
    try scanned.library.setFavorite(saga, true)
    #expect(try scanned.library.favorites() == [saga.reference])
    #expect(try scanned.library.isFavorite(saga))

    try scanned.library.setFavorite(saga, false)
    #expect(try scanned.library.favorites().isEmpty)
    #expect(try !scanned.library.isFavorite(saga))
  }

  @Test func writesTheSpecFormat() throws {
    let scanned = try ScannedLibrary()
    try scanned.library.setFavorite(try scanned.issue(sagaOne), true)
    let yaml = try String(contentsOf: scanned.library.stateFolder.appending(path: "favorites.yml"), encoding: .utf8)
    #expect(yaml.hasPrefix("---\nitems:\n- root: main\n"))
  }
}

import Foundation
import Testing

@testable import LongboxKit

@Suite struct SearchTests {
  private let sagaOne = "Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz"
  private let sagaOneCopy = "Inbox/Saga v01 001 (2012) copy.cbz"
  private let sagaTwo = "Inbox/Saga_002 (Image) (2012) (digital) (Son of Ultron-Empire).cbz"
  private let sagaThree = "Publishers/Image/Saga v01 (2012)/Saga v01 003 (2012).cbz"
  private let sandman = "Publishers/DC Comics/Sandman, The v02 (1989)/Sandman, The v02 001 (1989).cbz"

  @Test func matchesTextFieldsAsCaseInsensitiveSubstrings() throws {
    let library = try ScannedLibrary()
    #expect(try library.paths("publisher:image") == [sagaTwo, sagaOneCopy, sagaOne, sagaThree])
    #expect(try library.paths(#"writer:"brian k""#) == [sagaOneCopy, sagaOne, sagaThree])
    #expect(try library.paths("path:sandman") == [sandman])
  }

  @Test func matchesAWholeValueWithEquals() throws {
    let library = try ScannedLibrary()
    #expect(try library.paths("publisher:=image") == [sagaTwo])
    #expect(try library.paths(#"publisher:="Image Comics""#) == [sagaOneCopy, sagaOne, sagaThree])
    #expect(try library.paths(#"series:="the sandman""#) == [sandman])
    #expect(try library.paths("series:=sag").isEmpty)
  }

  @Test func matchesAMissingValueWithEqualsNothing() throws {
    let library = try ScannedLibrary()
    #expect(try library.paths(#"publisher:="""#) == ["Inbox/broken.cbz"])
  }

  @Test func matchesArtistsInEveryArtRole() throws {
    let library = try ScannedLibrary()
    #expect(try library.paths("artist:staples") == [sagaOneCopy, sagaOne, sagaThree])
    #expect(try library.paths("artist:rathburn").count == 1)
  }

  @Test func matchesNumbersExactly() throws {
    let library = try ScannedLibrary()
    #expect(try library.paths("year:1989") == [sandman])
    #expect(try library.paths("number:3") == [sagaThree])
    #expect(try library.paths("volume:2") == [sandman])
    #expect(try library.paths("year:198").isEmpty)
    #expect(try library.paths("year:soon").isEmpty)
  }

  @Test func matchesBareTextInAnyFullTextColumn() throws {
    let library = try ScannedLibrary()
    #expect(try library.paths("soldiers") == [sagaOneCopy, sagaOne])
    #expect(try library.paths("sag") == [sagaTwo, sagaOneCopy, sagaOne, sagaThree])
    #expect(try library.paths(#""fall in love""#) == [sagaOneCopy, sagaOne])
  }

  @Test func matchesEachBareWordOnItsOwn() throws {
    let library = try ScannedLibrary()
    #expect(try library.paths("vaugh sag") == [sagaOneCopy, sagaOne, sagaThree])
    #expect(try library.paths("vaughan sandman").isEmpty)
  }

  @Test func needsEveryTermToMatch() throws {
    let library = try ScannedLibrary()
    #expect(try library.paths("saga number:3") == [sagaThree])
  }

  @Test func findsIssuesWithoutMetadata() throws {
    let library = try ScannedLibrary()
    #expect(try library.paths("missing:metadata") == ["Inbox/broken.cbz", sandman, sagaTwo])
  }

  @Test func findsReadAndUnreadIssues() throws {
    let library = try ScannedLibrary()
    let read: Set<Int64> = [try library.issue(sagaOne).id!]
    #expect(try library.paths("read:yes", readIssues: read) == [sagaOne])
    #expect(try library.paths("series:saga read:no", readIssues: read) == [sagaTwo, sagaOneCopy, sagaThree])
  }

  @Test func findsEverythingForAnEmptyQuery() throws {
    let library = try ScannedLibrary()
    #expect(try library.paths("").count == 7)
  }

  @Test func treatsSQLWildcardsAsText() throws {
    let library = try ScannedLibrary()
    #expect(try library.paths("series:%").isEmpty)
    #expect(try library.paths("series:_").isEmpty)
  }

  @Test func sortsNumbersNaturally() {
    func issue(_ number: String) -> Longbox.IssueDetails {
      var issue = Longbox.IssueDetails(
        root: "main", path: number, size: 0, modified: 0, fingerprint: "", format: "cbz", metadataSource: .filename)
      issue.number = number
      return issue
    }
    let sorted = Longbox.Index.sorted([issue("10"), issue("9"), issue("1.5"), issue("1")])
    #expect(sorted.map(\.number) == ["1", "1.5", "9", "10"])
  }
}

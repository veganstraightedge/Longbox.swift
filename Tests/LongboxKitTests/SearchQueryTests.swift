import Testing

@testable import LongboxKit

@Suite struct SearchQueryTests {
  @Test func readsBareTerms() throws {
    let query = try Longbox.SearchQuery("saga vaughan")
    #expect(query.terms == [.text("saga"), .text("vaughan")])
  }

  @Test func readsFieldTerms() throws {
    let query = try Longbox.SearchQuery("publisher:Image year:2012")
    #expect(query.terms == [.field(.publisher, "Image"), .field(.year, "2012")])
  }

  @Test func readsQuotedValues() throws {
    let query = try Longbox.SearchQuery(#"writer:"Kelly Sue" "bitch planet""#)
    #expect(query.terms == [.field(.writer, "Kelly Sue"), .text("bitch planet")])
  }

  @Test func readsExactFieldTerms() throws {
    #expect(try Longbox.SearchQuery("publisher:=Image").terms == [.exactField(.publisher, "Image")])
    #expect(try Longbox.SearchQuery(#"series:="The Sandman""#).terms == [.exactField(.series, "The Sandman")])
    #expect(try Longbox.SearchQuery(#"publisher:="""#).terms == [.exactField(.publisher, "")])
    #expect(
      try Longbox.SearchQuery(arguments: ["publisher:=Image Comics"]).terms == [.exactField(.publisher, "Image Comics")])
  }

  @Test func readsAnExactReadOrMissingTermAsTheUsualOne() throws {
    #expect(try Longbox.SearchQuery("read:=yes").terms == [.field(.read, "yes")])
  }

  @Test func readsFieldNamesInAnyCase() throws {
    #expect(try Longbox.SearchQuery("Series:Saga").terms == [.field(.series, "Saga")])
  }

  @Test func refusesAnUnknownField() {
    #expect(throws: LongboxError.invalidQuery("unknown field batman")) { try Longbox.SearchQuery("Batman:Year") }
  }

  @Test func readsAColonAfterOtherCharactersAsText() throws {
    #expect(try Longbox.SearchQuery("12:30").terms == [.text("12:30")])
  }

  @Test func readsEveryField() throws {
    let names = [
      "series", "title", "publisher", "imprint", "writer", "artist", "character", "team", "arc", "genre", "tag",
      "year", "number", "volume", "format", "path",
    ]
    for name in names {
      #expect(try Longbox.SearchQuery("\(name):x").terms.first?.isField == true, "\(name)")
    }
    #expect(try Longbox.SearchQuery("read:yes read:NO").terms == [.field(.read, "yes"), .field(.read, "NO")])
    #expect(try Longbox.SearchQuery("missing:metadata").terms == [.field(.missing, "metadata")])
  }

  @Test func readsAnEmptyQuery() throws {
    #expect(try Longbox.SearchQuery("   ").terms.isEmpty)
  }

  @Test func refusesAnUnclosedQuote() {
    #expect(throws: LongboxError.invalidQuery(#"unclosed quote in writer:"Kelly"#)) {
      try Longbox.SearchQuery(#"writer:"Kelly"#)
    }
  }

  @Test func refusesAFieldWithNoValue() {
    #expect(throws: LongboxError.invalidQuery("no value for series:")) { try Longbox.SearchQuery("series:") }
  }

  @Test func refusesAnUnknownReadValue() {
    #expect(throws: LongboxError.invalidQuery("read: takes yes or no")) { try Longbox.SearchQuery("read:maybe") }
  }

  @Test func refusesAnUnknownMissingValue() {
    #expect(throws: LongboxError.invalidQuery("missing: takes metadata")) { try Longbox.SearchQuery("missing:covers") }
  }

  @Test func readsShellArguments() throws {
    let query = try Longbox.SearchQuery(arguments: ["writer:Kelly Sue", "bitch planet", "year:2014"])
    #expect(query.terms == [.field(.writer, "Kelly Sue"), .text("bitch planet"), .field(.year, "2014")])
  }

  @Test func keepsQuotesAlreadyThereInArguments() throws {
    let query = try Longbox.SearchQuery(arguments: [#"writer:"Kelly Sue""#, "saga"])
    #expect(query.terms == [.field(.writer, "Kelly Sue"), .text("saga")])
  }
}

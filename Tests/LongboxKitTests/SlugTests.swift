import Testing

@testable import LongboxKit

@Suite struct SlugTests {
  @Test func lowercasesAndHyphenates() {
    #expect(Longbox.Slug.make("Summer Reading") == "summer-reading")
    #expect(Longbox.Slug.make("Sandman, The v02") == "sandman-the-v02")
  }

  @Test func dropsAccents() {
    #expect(Longbox.Slug.make("Astérix & Obélix") == "asterix-obelix")
  }

  @Test func trimsHyphens() {
    #expect(Longbox.Slug.make("  ¡Saga! ") == "saga")
  }

  @Test func namesAnEmptySlugUntitled() {
    #expect(Longbox.Slug.make("") == "untitled")
    #expect(Longbox.Slug.make("漫画") == "untitled")
  }

  @Test func numbersAClash() {
    #expect(Longbox.Slug.make("Saga", avoiding: ["saga"]) == "saga-2")
    #expect(Longbox.Slug.make("Saga", avoiding: ["saga", "saga-2"]) == "saga-3")
    #expect(Longbox.Slug.make("Saga", avoiding: ["saga-2"]) == "saga")
  }
}

//
// IssueDetails+Changes.swift
// LongboxKit
//

extension Longbox.IssueDetails {
  /// These details with `changes` made.
  ///
  /// The changes are `ComicInfo.xml` element names and their new values, where an empty value clears
  /// one. Elements the index doesn't keep are ignored.
  public func applying(_ changes: [String: String]) -> Longbox.IssueDetails {
    var details = self
    for (element, value) in changes {
      let text: String? = value.isEmpty ? nil : value
      let number = text.flatMap { Int($0) }
      switch element {
      case "AgeRating": details.ageRating = text
      case "Characters": details.characters = text
      case "Colorist": details.colorist = text
      case "CoverArtist": details.coverArtist = text
      case "Editor": details.editor = text
      case "Genre": details.genre = text
      case "Imprint": details.imprint = text
      case "Inker": details.inker = text
      case "Letterer": details.letterer = text
      case "Manga": details.manga = text
      case "Month": details.month = number
      case "Number": details.number = text
      case "PageCount": details.pageCount = number
      case "Penciller": details.penciller = text
      case "Publisher": details.publisher = text
      case "Series": details.series = text
      case "StoryArc": details.storyArc = text
      case "Summary": details.summary = text
      case "Teams": details.teams = text
      case "Title": details.title = text
      case "Volume": details.volume = number
      case "Writer": details.writer = text
      case "Year": details.year = number
      case "Web":
        details.web = text
        let links = (text ?? "").split(separator: " ").map(String.init)
        details.identifiers = Longbox.MetadataIdentifiers(webLinks: links)
      default: continue
      }
    }
    return details
  }
}

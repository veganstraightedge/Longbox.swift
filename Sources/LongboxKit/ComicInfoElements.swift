//
// ComicInfoElements.swift
// LongboxKit
//

extension Longbox {
  /// The `ComicInfo.xml` elements ComicInfo.swift models, and the keys it encodes them under.
  enum ComicInfoElements {
    /// Each element name, and its key in ComicInfo.swift's JSON.
    static let codingKeys: [String: String] = [
      "AgeRating": "ageRating", "AlternateCount": "alternateCount", "AlternateNumber": "alternateNumber",
      "AlternateSeries": "alternateSeries", "BlackAndWhite": "blackAndWhite", "Characters": "charactersRawData",
      "Colorist": "colorist", "CommunityRating": "communityRating", "Count": "count", "CoverArtist": "coverArtist",
      "Day": "day", "Editor": "editor", "Format": "format", "Genre": "genreRawData", "Imprint": "imprint",
      "Inker": "inker", "LanguageISO": "languageISO", "Letterer": "letterer", "Locations": "locationsRawData",
      "MainCharacterOrTeam": "mainCharacterOrTeam", "Manga": "manga", "Month": "month", "Notes": "notes",
      "Number": "number", "PageCount": "pageCount", "Penciller": "penciller", "Publisher": "publisher",
      "Review": "review", "ScanInformation": "scanInformation", "Series": "series", "SeriesGroup": "seriesGroup",
      "StoryArc": "storyArc", "StoryArcNumber": "storyArcNumber", "Summary": "summary", "Teams": "teamsRawData",
      "Title": "title", "Translator": "translator", "Volume": "volume", "Web": "webRawData", "Writer": "writer",
      "Year": "year",
    ]
  }
}

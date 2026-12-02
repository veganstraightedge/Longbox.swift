//
// IssueDetails.swift
// LongboxKit
//

import ComicBook
import ComicInfo
import Foundation

extension Longbox {
  /// What the library knows about one comic file, as one row of the index.
  ///
  /// That's where it is, its fingerprint, and its details from its `ComicInfo.xml`, or else from its
  /// file and folder names.
  public struct IssueDetails: Equatable, Hashable, Sendable {
    /// The extensions of comic files, lowercase.
    public static let comicExtensions: Set<String> = ["cbz", "cbr", "cb7", "cbt", "cba", "pdf", "epub"]

    /// The extensions of formats whose `ComicInfo.xml` can be written.
    public static let writableExtensions: Set<String> = ["cbz", "cb7", "cbt"]

    /// The row id in the index, or nil for details not read from it.
    public var id: Int64?
    /// The id of the content root the file is in.
    public var root: String
    /// The file's path in its content root, `/`-separated.
    public var path: String
    /// The file's size in bytes.
    public var size: Int
    /// The file's modification time, in seconds since 1970.
    public var modified: Double
    /// The file's ``Fingerprint``.
    public var fingerprint: String
    /// The file's extension, lowercase, such as `cbz`.
    public var format: String
    /// Where the details came from.
    public var metadataSource: MetadataSource

    public var series: String?
    public var number: String?
    public var volume: Int?
    public var year: Int?
    public var month: Int?
    public var title: String?
    public var publisher: String?
    public var imprint: String?
    public var writer: String?
    public var penciller: String?
    public var inker: String?
    public var colorist: String?
    public var letterer: String?
    public var coverArtist: String?
    public var editor: String?
    public var summary: String?
    public var genre: String?
    /// The `@Tags` in the file name, space-separated, such as `@Adult`.
    public var tags: String?
    public var characters: String?
    public var teams: String?
    public var storyArc: String?
    /// The `Web` links, space-separated.
    public var web: String?
    public var pageCount: Int?
    public var manga: String?
    public var ageRating: String?
    /// The issue's ids in the online comic databases.
    public var identifiers: MetadataIdentifiers
    /// When the index first saw the file, in seconds since 1970, or nil for details not read from it.
    public var added: Double?

    public init(
      root: String, path: String, size: Int, modified: Double, fingerprint: String, format: String,
      metadataSource: MetadataSource
    ) {
      self.root = root
      self.path = path
      self.size = size
      self.modified = modified
      self.fingerprint = fingerprint
      self.format = format
      self.metadataSource = metadataSource
      self.identifiers = MetadataIdentifiers()
    }

    /// The details of the comic `file`, at `path` in content root `root`.
    ///
    /// Each detail comes from the comic's `ComicInfo.xml` when it has one; the series, volume,
    /// number and year then come from the file name, the series from its series folder, and the
    /// publisher from its publisher folder or a `[Publisher]` in the file name. A comic that can't be
    /// opened is read from its names alone.
    ///
    /// - Parameter cleaner: The library's file name rules, used to read a name that isn't clean yet.
    public static func read(
      _ file: URL, root: String, path: String, cleaner: ComicInfo.FilenameCleaner = ComicInfo.FilenameCleaner()
    ) throws -> IssueDetails {
      let attributes = try FileManager.default.attributesOfItem(atPath: file.path)
      let size = (attributes[.size] as? NSNumber)?.intValue ?? 0
      let modified = (attributes[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
      let comic = try? ComicBook(path: file.path)
      let info = (try? comic?.info()) ?? nil

      var details = IssueDetails(
        root: root, path: path, size: size, modified: modified, fingerprint: try Fingerprint.of(file),
        format: file.pathExtension.lowercased(), metadataSource: info == nil ? .filename : .comicInfo
      )
      if let info { details.fill(from: info) }
      details.fillBlanks(fromPath: path, cleaner: cleaner)
      if details.pageCount == nil, let pageCount = try? comic?.pageCount() { details.pageCount = pageCount }
      return details
    }

    /// The series named by a series folder: the folder name without its ` (yyyy)` and ` v##`.
    public static func seriesFolderName(_ folder: String) -> String {
      folder
        .replacing(/\s*\(\d{4}\)\s*$/, with: "")
        .replacing(/\s+v\d+\s*$/, with: "")
        .trimmingCharacters(in: .whitespaces)
    }

    /// A reference that points at this issue.
    public var reference: IssueReference {
      IssueReference(root: root, path: path, size: size, fingerprint: fingerprint, identifiers: identifiers)
    }

    /// The file's name, with its extension.
    public var filename: String { (path as NSString).lastPathComponent }

    // MARK: - Private

    private mutating func fill(from info: ComicInfo.Issue) {
      series = info.series
      number = info.number
      volume = info.volume
      year = info.year
      month = info.month
      title = info.title
      publisher = info.publisher
      imprint = info.imprint
      writer = info.writer
      penciller = info.penciller
      inker = info.inker
      colorist = info.colorist
      letterer = info.letterer
      coverArtist = info.coverArtist
      editor = info.editor
      summary = info.summary
      genre = info.genreRawData
      characters = info.charactersRawData
      teams = info.teamsRawData
      storyArc = info.storyArc
      web = info.webRawData
      pageCount = info.pageCount
      manga = info.manga?.rawValue
      ageRating = info.ageRating?.rawValue
      identifiers = MetadataIdentifiers(webLinks: info.webLinks)
    }

    /// What a file name, without its extension, says about the comic, read with comicinfo's
    /// `FilenameCleaner` after cleaning it, and the `@Tags` in it.
    static func parseFilename(
      _ name: String, cleaner: ComicInfo.FilenameCleaner
    ) -> (issue: ComicInfo.Issue, tags: [String]) {
      let cleaned = cleaner.clean(name)
      let tags = cleaned.matches(of: /@\w+/).map { String($0.output) }
      let withoutTags = cleaned.replacing(/@\w+/, with: "")
      return (cleaner.parse(withoutTags), tags)
    }

    private mutating func fillBlanks(fromPath path: String, cleaner: ComicInfo.FilenameCleaner) {
      let folders = path.split(separator: "/").dropLast().map(String.init)
      let name = ((path as NSString).lastPathComponent as NSString).deletingPathExtension
      let (parsed, tags) = Self.parseFilename(name, cleaner: cleaner)

      let inPublishers = folders.first == Library.publishersFolderName
      let publisherFolder = inPublishers && folders.count >= 2 ? folders[1] : nil
      let seriesFolder = inPublishers && folders.count >= 3 ? folders.last.map(Self.seriesFolderName) : nil

      series = series ?? parsed.series ?? seriesFolder
      volume = volume ?? parsed.volume
      number = number ?? parsed.number
      year = year ?? parsed.year
      publisher = publisher ?? publisherFolder ?? parsed.publisher
      if !tags.isEmpty { self.tags = tags.joined(separator: " ") }
    }
  }
}

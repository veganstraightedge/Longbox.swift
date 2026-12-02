//
// Index.swift
// LongboxKit
//

import Foundation

extension Longbox {
  /// The library's index: a SQLite database of every issue's details, with full-text search.
  ///
  /// It's derived data: a scan can always rebuild it from the comic files. It keeps the rows of
  /// content roots that aren't reachable, so a library can be searched with its drive unplugged.
  public final class Index {
    /// The columns of `issues` that hold an issue's details, in order.
    static let columns = [
      "root", "path", "size", "mtime", "fingerprint", "format", "metadata_source",
      "series", "number", "volume", "year", "month", "title",
      "publisher", "imprint", "writer", "penciller", "inker", "colorist", "letterer",
      "cover_artist", "editor", "summary", "genre", "tags", "characters", "teams",
      "story_arc", "web", "page_count", "manga", "age_rating",
      "metron", "comic_vine", "gcd", "added",
    ]

    /// The columns of `issues_fts`, which full-text search looks in.
    static let fullTextColumns = [
      "series", "title", "publisher", "writer", "penciller", "inker", "colorist", "cover_artist", "summary",
      "characters", "teams", "story_arc", "genre", "tags", "path",
    ]

    let database: SQLiteDatabase

    /// The folder of cover thumbnails beside the index: `covers/<fingerprint>.jpg`.
    public let coversFolder: URL

    /// The cover thumbnail of the file with `fingerprint`, which may not have been made yet.
    public func coverURL(fingerprint: String) -> URL {
      coversFolder.appending(path: "\(fingerprint).jpg")
    }

    /// The folder of cover thumbnails beside the index at `indexURL`, without opening it.
    public static func coversFolder(indexURL: URL) -> URL {
      indexURL.deletingLastPathComponent().appending(path: "covers")
    }

    /// The cover thumbnail of the file with `fingerprint`, beside the index at `indexURL`, without opening it.
    public static func coverURL(fingerprint: String, indexURL: URL) -> URL {
      coversFolder(indexURL: indexURL).appending(path: "\(fingerprint).jpg")
    }

    /// Opens the index at `url`, making it, and its folder, if it isn't there.
    public init(at url: URL) throws {
      try FileManager.default.createDirectory(
        at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
      database = try SQLiteDatabase(path: url.path)
      // Readers, such as a server's connection, don't wait for a writer, and the other way round.
      _ = try database.rows("PRAGMA journal_mode = WAL")
      coversFolder = Self.coversFolder(indexURL: url)
      try database.execute(Self.schema)
      try addAddedColumn()
    }

    /// Where the command-line tools keep a library's index:
    /// `$XDG_DATA_HOME/longbox/<library id>/index.sqlite3`, by default under `~/.local/share`.
    public static func defaultURL(
      libraryID: String, environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> URL {
      let dataHome =
        environment["XDG_DATA_HOME"].map { URL(filePath: $0) }
        ?? URL(filePath: environment["HOME"] ?? NSHomeDirectory()).appending(path: ".local/share")
      return dataHome.appending(path: "longbox/\(libraryID)/index.sqlite3")
    }

    // MARK: - Issues

    /// Stores an issue's details, replacing the row for the same root and path.
    public func save(_ details: IssueDetails) throws {
      let names = Self.columns.joined(separator: ", ")
      let placeholders = Self.columns.map { _ in "?" }.joined(separator: ", ")
      // `added` keeps when the file was first seen.
      let updates = Self.columns.dropFirst(2).filter { $0 != "added" }.map { "\($0) = excluded.\($0)" }
        .joined(separator: ", ")
      try database.execute(
        "INSERT INTO issues (\(names)) VALUES (\(placeholders)) ON CONFLICT (root, path) DO UPDATE SET \(updates)",
        Self.values(of: details))
    }

    /// The issue at `path` in content root `root`, or nil.
    public func issue(root: String, path: String) throws -> IssueDetails? {
      try issues(where: "root = ? AND path = ?", [root, path]).first
    }

    /// Every issue.
    public func issues() throws -> [IssueDetails] {
      try issues(where: "1")
    }

    /// The issues in content root `root`.
    public func issues(root: String) throws -> [IssueDetails] {
      try issues(where: "root = ?", [root])
    }

    /// Removes the issue at `path` in content root `root`.
    public func remove(root: String, path: String) throws {
      try database.execute("DELETE FROM issues WHERE root = ? AND path = ?", [root, path])
    }

    /// The issues whose row matches the SQL condition `condition`.
    func issues(
      where condition: String, _ values: [SQLiteDatabase.Value] = [], orderedBy order: String = "id"
    ) throws -> [IssueDetails] {
      try database.rows("SELECT * FROM issues WHERE \(condition) ORDER BY \(order)", values).map(Self.details(from:))
    }

    /// How many issues full-text search finds for `query`, in FTS5 syntax.
    func fullTextMatches(_ query: String) throws -> Int {
      try database.rows("SELECT rowid FROM issues_fts WHERE issues_fts MATCH ?", [query]).count
    }

    // MARK: - Roots

    /// Notes that content root `root` was scanned at `date`.
    public func recordScan(of root: ContentRoot, at date: Date) throws {
      try database.execute(
        "INSERT INTO roots (id, path, last_scanned) VALUES (?, ?, ?) "
          + "ON CONFLICT (id) DO UPDATE SET path = excluded.path, last_scanned = excluded.last_scanned",
        [root.id, root.path, Timestamp.string(from: date)])
    }

    /// When content root `root` was last scanned, or nil if it never was.
    public func lastScanned(root: String) throws -> Date? {
      let rows = try database.rows("SELECT last_scanned FROM roots WHERE id = ?", [root])
      return (rows.first?["last_scanned"] as? String).flatMap(Timestamp.date(from:))
    }

    /// Every fingerprint in the index.
    func fingerprints() throws -> Set<String> {
      Set(try database.rows("SELECT DISTINCT fingerprint FROM issues").compactMap { $0["fingerprint"] as? String })
    }

    /// Runs `body` in one transaction, so its writes are committed together.
    func inTransaction<Result>(_ body: () throws -> Result) throws -> Result {
      try database.transaction(body)
    }

    // MARK: - Private

    /// Adds `added` to an index made before it, filled with each file's modification time.
    private func addAddedColumn() throws {
      let columns = try database.rows("PRAGMA table_info(issues)").compactMap { $0["name"] as? String }
      guard !columns.contains("added") else { return }
      try database.execute("ALTER TABLE issues ADD COLUMN added REAL")
      try database.execute("UPDATE issues SET added = mtime")
    }

    private static func values(of details: IssueDetails) -> [SQLiteDatabase.Value] {
      [
        details.root, details.path, details.size, details.modified, details.fingerprint, details.format,
        details.metadataSource.rawValue,
        details.series, details.number, details.volume, details.year, details.month, details.title,
        details.publisher, details.imprint, details.writer, details.penciller, details.inker, details.colorist,
        details.letterer, details.coverArtist, details.editor, details.summary, details.genre, details.tags,
        details.characters, details.teams, details.storyArc, details.web, details.pageCount, details.manga,
        details.ageRating, details.identifiers.metron, details.identifiers.comicVine,
        details.identifiers.grandComicsDatabase, details.added ?? Date().timeIntervalSince1970,
      ]
    }

    private static func details(from row: SQLiteDatabase.Row) -> IssueDetails {
      var details = IssueDetails(
        root: row["root"] as? String ?? "",
        path: row["path"] as? String ?? "",
        size: integer(row["size"]) ?? 0,
        modified: row["mtime"] as? Double ?? Double(row["mtime"] as? Int64 ?? 0),
        fingerprint: row["fingerprint"] as? String ?? "",
        format: row["format"] as? String ?? "",
        metadataSource: MetadataSource(rawValue: row["metadata_source"] as? String ?? "") ?? .filename
      )
      details.id = row["id"] as? Int64
      details.series = row["series"] as? String
      details.number = row["number"] as? String
      details.volume = integer(row["volume"])
      details.year = integer(row["year"])
      details.month = integer(row["month"])
      details.title = row["title"] as? String
      details.publisher = row["publisher"] as? String
      details.imprint = row["imprint"] as? String
      details.writer = row["writer"] as? String
      details.penciller = row["penciller"] as? String
      details.inker = row["inker"] as? String
      details.colorist = row["colorist"] as? String
      details.letterer = row["letterer"] as? String
      details.coverArtist = row["cover_artist"] as? String
      details.editor = row["editor"] as? String
      details.summary = row["summary"] as? String
      details.genre = row["genre"] as? String
      details.tags = row["tags"] as? String
      details.characters = row["characters"] as? String
      details.teams = row["teams"] as? String
      details.storyArc = row["story_arc"] as? String
      details.web = row["web"] as? String
      details.pageCount = integer(row["page_count"])
      details.manga = row["manga"] as? String
      details.ageRating = row["age_rating"] as? String
      details.identifiers = MetadataIdentifiers(
        metron: row["metron"] as? String,
        comicVine: row["comic_vine"] as? String,
        grandComicsDatabase: row["gcd"] as? String
      )
      details.added = row["added"] as? Double ?? (row["added"] as? Int64).map(Double.init)
      return details
    }

    private static func integer(_ value: Any?) -> Int? {
      (value as? Int64).map { Int($0) }
    }

    private static var schema: String {
      let fullText = fullTextColumns.joined(separator: ", ")
      let newValues = fullTextColumns.map { "new.\($0)" }.joined(separator: ", ")
      let oldValues = fullTextColumns.map { "old.\($0)" }.joined(separator: ", ")
      return """
        CREATE TABLE IF NOT EXISTS roots (id TEXT PRIMARY KEY, path TEXT NOT NULL, last_scanned TEXT);
        CREATE TABLE IF NOT EXISTS issues (
          id INTEGER PRIMARY KEY,
          root TEXT NOT NULL, path TEXT NOT NULL,
          size INTEGER NOT NULL, mtime REAL NOT NULL, added REAL, fingerprint TEXT NOT NULL, format TEXT NOT NULL,
          metadata_source TEXT NOT NULL,
          series TEXT, number TEXT, volume INTEGER, year INTEGER, month INTEGER, title TEXT,
          publisher TEXT, imprint TEXT, writer TEXT, penciller TEXT, inker TEXT, colorist TEXT, letterer TEXT,
          cover_artist TEXT, editor TEXT, summary TEXT, genre TEXT, tags TEXT, characters TEXT, teams TEXT,
          story_arc TEXT, web TEXT, page_count INTEGER, manga TEXT, age_rating TEXT,
          metron TEXT, comic_vine TEXT, gcd TEXT,
          UNIQUE (root, path)
        );
        CREATE VIRTUAL TABLE IF NOT EXISTS issues_fts USING fts5(
          \(fullText),
          content='issues', content_rowid='id'
        );
        CREATE TRIGGER IF NOT EXISTS issues_after_insert AFTER INSERT ON issues BEGIN
          INSERT INTO issues_fts (rowid, \(fullText)) VALUES (new.id, \(newValues));
        END;
        CREATE TRIGGER IF NOT EXISTS issues_after_delete AFTER DELETE ON issues BEGIN
          INSERT INTO issues_fts (issues_fts, rowid, \(fullText)) VALUES ('delete', old.id, \(oldValues));
        END;
        CREATE TRIGGER IF NOT EXISTS issues_after_update AFTER UPDATE ON issues BEGIN
          INSERT INTO issues_fts (issues_fts, rowid, \(fullText)) VALUES ('delete', old.id, \(oldValues));
          INSERT INTO issues_fts (rowid, \(fullText)) VALUES (new.id, \(newValues));
        END;
        """
    }
  }
}

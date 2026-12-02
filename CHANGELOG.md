# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.9.0] - 2026-12-02

### Added

- **`Longbox.WatchFolder`** and **`longbox watch DIR [--move] [--interval SECONDS]`**, as the longbox gem has them: polls a folder (30 seconds apart by default) and imports each comic file once its size is the same two polls running, then organizes. Hidden files and folders and partial downloads (`.part`, `.!qB`, `.tmp`, `.crdownload`) are skipped, and each file is imported once. `poll(index:)` looks once; `run(index:interval:polls:wait:onResults:)` keeps looking, waiting with the `wait` given.
- **`longbox in-progress`**: the issues being read, past page 1 and not read, most recently read first.

### Fixed

- **A file another app renamed or moved within its content root keeps its `added` time**: a scan matches it to the file gone from that root by fingerprint and size, as the longbox gem does.

## [0.8.0] - 2026-12-02

### Changed

- **Async library work runs on the caller's actor**: `Library.scan(into:covers:batchSize:progress:)`, `download(itemIDs:from:index:credentials:session:progress:)`, `browse(sourceNamed:…)`, `search(sources:…)` and `applyMetadata(matchID:to:lookup:index:)` are `nonisolated(nonsending)`, so an actor that owns a library and its index can call them under Swift 6 strict concurrency without wrapping them in `@unchecked Sendable`.
- **The index opens in WAL journal mode with a 5-second busy timeout**, as the library format now says, so another connection to it (such as the OPDS server's) reads while a scan commits, and waits for a lock rather than failing with "database is locked". A new index has `added` right after `mtime`, as the format lists it.

## [0.7.0] - 2026-12-02

### Added

- **`Longbox.Sources`**, the library's comic book sources and their logins as a `Sendable` value an actor can hold (`Library.sources(credentials:session:)`): `source(named:)`, `browse(sourceNamed:groupID:cursor:)`, `search(_:)`, `download(itemIDs:from:to:progress:)`, and `cover(of:from:)`, which fetches an item's cover through its source, signing in to a catalog's own server, or makes it from a folder source's file.
- **Download progress**: `Library.download(itemIDs:from:index:credentials:session:progress:)` reports `ItemDownloadProgress` (the item's id and its `DownloadProgress`).

- **`Index.coverURL(fingerprint:indexURL:)`** and **`Index.coversFolder(indexURL:)`**: where a cover thumbnail is, without opening the index.
- **A scan that reports progress and can be cancelled**: `scan(into:covers:batchSize:progress:)` is async; it commits each batch of files (200 by default) in one transaction, reports `ScanProgress` (files scanned of the total, and the root) after it, yields between batches, and stops with `CancellationError` when its task is cancelled, keeping what it indexed. The plain `scan(into:covers:)` commits in batches too.
- **Scans remove cover thumbnails** whose fingerprints no indexed issue has (`ScanReport.coversRemoved`); covers of unreachable roots' issues stay.
- **When an issue was added**: an `added` column in the index (`IssueDetails.added`), the time the file was first seen, kept when it changes or moves. An older index gets the column, filled with each file's modification time. The OPDS server's Recently Added sorts by it. Documented in `doc/library-format.md`.
- **`Library.applyPendingChange(_:index:originals:force:)`**: applies one queued change; with `force`, even though its file changed since it was queued. A missing issue or a taken destination is still a conflict. `longbox pending` lists each change's id, and `longbox pending apply --force ID` forces one.
- **`Library.inProgressIssues(in:)`**: issues left past their first page and not read, most recently read first, from one pass over the progress files.
- **Exact search matches**: `field:=value` or `field:="quoted value"` matches the whole value, in any case (`publisher:=Image` finds Image, not Image Comics), and `field:=""` matches issues without one (`SearchTerm.exactField`). Documented in `doc/library-format.md`.
- **`Library.issue(fingerprint:index:)`** and **`Index.issues(fingerprint:)`**: of the files that share a fingerprint, the first by root and path that can be reached.

### Fixed

- **The OPDS server serves a reachable copy** of a comic whose fingerprint is shared, rather than answering 404 because the first copy by root and path is on an unplugged drive.

## [0.6.0] - 2026-12-02

### Added

- **ComicRack reading lists (`.cbl`)**, as the longbox gem has them (`Longbox.ComicRackList`). Importing makes a List, finding each book by a `Database` id (`cv`, `gcd`, `metron`), or else by series (in any case) and number (ignoring leading zeros), preferring the same cover year, then the same volume or series start year; a book it can't find is kept as a missing reference with its ids and "Series #Number (Year)" as its path, and reported. Exporting writes each issue it can find with its series, number, series start year as `Volume`, cover year and database ids, leaving out and counting missing items.
- **`longbox lists import FILE.cbl [--name NAME]`** and **`longbox lists export NAME FILE.cbl`**.

## [0.5.0] - 2026-12-02

### Added

- **OPDS catalogs as comic sources**, through [ComicBookSourceOPDS.swift](https://github.com/veganstraightedge/ComicBookSourceOPDS.swift): `{name, kind: opds, url}` in `_longbox/sources.yml` (http or https only). A catalog's login is `sources: {<name>: {username, password}}` in `~/.config/longbox/credentials.yml` (`Credentials.sourceLogins`, under the same mode 600 rule), matched by the source's exact name; without one it's asked anonymously. `Longbox.userAgent` (`Longbox/<version>`) is sent to catalogs.
- **`Library.removeSource(named:)`**, **`browse(sourceNamed:groupID:cursor:credentials:session:)`** and **`search(sources:credentials:session:)`**, which searches every source (the first page of each).
- **`longbox sources [list | add NAME --folder PATH | add NAME --opds URL | remove NAME | browse NAME [GROUP_ID] [--cursor C] | search QUERY… | download SOURCE ITEM_ID…]`**, as the longbox gem has it.

### Changed

- **`SourceRegistration`** keeps a folder's root or a catalog's URL as `location`; make one with `.folder(name:root:)` or `.opds(name:url:)`. `sources search` now searches every source, rather than one named source.

## [0.4.0] - 2026-12-02

### Added

- **`longbox serve [--bind ADDRESS] [--port PORT] [--user USER --password PASSWORD]`**: scans, then serves the library over OPDS until stopped.
- **`LongboxServer`**, a new library product: serves a library as an OPDS catalog, as the longbox gem's `longbox serve` does, with [OPDS.swift](https://github.com/veganstraightedge/OPDS.swift) for the feeds and [Hummingbird](https://github.com/hummingbird-project/hummingbird) 2 for HTTP. `OPDSServer` answers requests; `OPDSService` runs it (127.0.0.1:8080 by default, HTTP Basic auth with a user and password, or `LONGBOX_USER` and `LONGBOX_PASSWORD`).
  - OPDS 1.2 (Atom) under `/opds` and OPDS 2.0 (JSON) under `/opds/v2`; `/` redirects to `/opds`.
  - A root navigation feed (Publishers, Series, Lists, Recently Added, Search), and acquisition feeds for each publisher, series, List, Recently Added and search, 50 issues a page (`?page=N`), with a Read facet (`?read=yes|no`).
  - OpenSearch (`/opds/opensearch.xml`) for Atom and a templated search link for JSON, in the library's query syntax.
  - `/opds/issues/<fingerprint>/file/<file name>` (or just `/file`), `/cover` and `/pages/<n>?width=`, addressed by fingerprint so links last through rebuilding the index. File links end in the file name, so clients name downloads after it. Pages are streamed with the Page Streaming Extension; a GET (not a HEAD) records the page as reading progress.
  - Issues whose files can't be reached are listed without file or streaming links, and keep their saved cover. It never writes `_longbox.yml`.
- **`Longbox.IssueImages`**: an issue's cover (the one saved beside the index, else made from the file) and its pages, read one at a time without extracting, always as JPEG (a JPEG page that needs no scaling is sent as stored; anything else is re-encoded at quality 85), scaled down to a maximum width. `pageCount()` is nil when the file can't be reached.
- **`Index.issue(fingerprint:)`**: the issue with a fingerprint; of several files with the same one, the first by root and path.

## [0.3.0] - 2026-12-02

### Added

- **Cover thumbnails**: a scan makes `covers/<fingerprint>.jpg` beside the index for each comic without one (longest side 600 px, from its first page, through ComicBook.swift's `coverThumbnail()`); `Index.coverURL(fingerprint:)` finds it. `longbox scan --no-covers` skips them, and a later scan makes the missing ones. Needs ComicBook.swift 0.10.0, which also counts pages without extracting and reads EPUB.

- **`longbox` commands**: `smart-lists [new NAME QUERY… | show NAME | delete NAME]`, `favorites [add|remove FILE…]`, and `edit FILE… --set Element=Value`, which shows the edits in the index at once, writes them into files whose content root is reachable, and queues the rest.
- **Comic book sources** through ComicBookSource.swift: `Library.addSource(_:)`, `sourceRegistrations()` and `source(named:)` read and write `_longbox/sources.yml` (`sources: [{name, kind: folder, root}]`), and `download(itemIDs:from:index:)` downloads into a temporary folder, then imports into `Inbox/`. `longbox sources [list | add NAME FOLDER | search NAME QUERY… | download NAME ITEM…]`; `download` organizes afterwards.
- **`longbox metadata fetch|apply FILE… [--match ID] [--offline]`**: `fetch` asks the online databases, keeps their answers in the shared cache, and lists the matches; `apply` fills the blanks of each issue's ComicInfo.xml from a match (the best, unless `--match`), writing it now when its root is reachable and queueing it otherwise.
- **`Longbox.MetadataLookup`**: looks issues up in Metron, Comic Vine and the Grand Comics Database through ComicInfoLocal.swift's shared cache. `fetch(for:limit:)` asks the online sources and keeps their best matches' details; `matches(for:)` and `issue(matchID:for:)` read the cache alone, so they work offline. `changes(fillingBlanksOf:with:)` gives the element changes that fill only blanks, and `Library.applyMetadata(matchID:to:lookup:index:)` queues them as a pending edit. `Library.comicInfo(of:)` reads an issue's ComicInfo.xml, or makes one from the index when its root is offline.
- **`Longbox.Credentials`**: the Metron token and Comic Vine key, from `METRON_TOKEN` and `COMIC_VINE_API_KEY`, or else `~/.config/longbox/credentials.yml` (`metron_token`, `comic_vine_api_key`), which is refused unless only its owner can read it (mode 600).
- **Organizing learns publishers**, as `auto_publishers.rb` and `publishers.rb` did (`PublisherLearning`): an issue with no trusted publisher goes to the publisher whose folder already holds its series folder (in any case), else to a known publisher or alias found as a whole word in its file name. An unknown `[Bracket]` in a file name doesn't make a new publisher.
- **Moves tidy up after themselves**: organizing, cleaning and pending moves remove the folders they leave empty (keeping `Inbox/` and `Publishers/`), and point the Lists, favorites and progress that stored the old root and path at the new ones (`Library.updateStoredPaths(from:to:)`).

### Changed

- **`sync_destination` is never removed** from `_longbox.yml`: the scripts' `sync.rb` still reads it. Turning it into content roots happens in memory only, and the migrated keys are written only when a setting is changed.
- **A library with no `id` gets a derived one**: the first 32 hex characters of the SHA-256 of its metadata root's path, as a lowercase UUID (`Library.derivedID(for:)`), so its index stays in one place before the id is ever written. Opening, scanning, searching and reading never write `_longbox.yml`; `save()` writes the derived id on the first write. `init` uses the derived id too.
- **`doctor` works from the index alone**, so it runs with content roots offline; `doctor --deep` (`Library.doctor(index:deep:)`) also opens archives to find unreadable ones.
- **Edits keep what ComicInfo.xml already has**: `ComicInfoWriter` now edits the XML in place with AEXML, so elements Longbox doesn't model (such as `Tags`) survive; a changed element keeps its place, a new one goes at the end, an emptied one is removed. Any element name can be written. `ComicInfoWriter.applying(_:toXML:)` replaces `applying(_:to:)`.
- **`tags` in the index keeps the `@`**, space-separated (`@Adult @Favorite`), as the library format now says.

## [0.2.0] - 2026-12-02

### Added

- **`Longbox.PendingChange`**: edits and moves queued in `_longbox/pending/<uuid>.yml`. `Library.queueEdit(of:changes:index:)` merges into an edit already queued for the issue, and shows the changes in the index straight away; `queueMove(of:to:)` replaces the destination of a move already queued.
- **`Library.organize(index:dryRun:)`** and **`Longbox.Organizer`**: puts each issue at `Publishers/<Publisher>/<Series folder>/<file name>`, the file name from `filename_template` and the series folder from it without the number and with the first year of the series and volume. Publishers go by their canonical name; an issue with no publisher is grouped into its series folder in `Inbox/`; one with no series stays put. A taken destination is skipped, and a move into an unreachable root is queued. A dry run only says what would move.
- **`longbox` commands**: `organize [--dry-run]`, `import FILE… [--move]` (then organizes), `clean [--dry-run]`, `doctor`, `pending [apply]` (then organizes) and `sync DESTINATION`.
- **`Library.sync(to:)`**: backs the whole library up to another folder, as a library of its own with the same id: the metadata root's files to the destination, other content roots to `<destination>/<root id>/`. One-way and add-or-update only, by size and modification time, with plain file operations; it never deletes. Stamps `last_synced` (`SyncReport`).
- **`Library.importFiles(_:move:index:)`**: copies or moves comic files into `Inbox/` and indexes them, converting formats that can't be written to `.cbz` on the way in, and skipping taken names and files that aren't comics (`ImportResult`, `ImportOutcome`).
- **`Library.doctor(index:)`**: duplicates (same fingerprint and size), issues missing metadata, unreadable archives (opened only in reachable roots) and files that aren't `.cbz` (`DoctorReport`).
- **`Library.clean(index:dryRun:)`**: cleans the names of the comics in `Inbox/` with comicinfo's `FilenameCleaner` and the library's rules, as `issues.rb` did. Names that would clash are reported and left alone, as are names already taken (`FileRename`, `RenameOutcome`).
- **`Library.applyPendingChanges(index:originals:)`**: applies queued edits and moves whose content roots are reachable, oldest first, and reports the rest as waiting or as conflicts (`PendingReport`, `PendingConflict`, `PendingProblem`): a file whose fingerprint changed since it was queued, a missing issue, or a taken destination is kept, never overwritten.
- **`Longbox.ComicInfoWriter`**: writes `ComicInfo.xml` element changes into a comic, in place for `.cbz`, `.cb7` and `.cbt`, and by converting any other format to a `.cbz` beside it, the original going to the Trash or a folder (`OriginalsDisposal`).
- **`IssueDetails.applying(_:)`**: details with `ComicInfo.xml` element changes made.

### Changed

- **Needs ComicInfo.swift 1.13.0**, for its `FilenameCleaner` and the `{series:sort}` and `{volume:N}` template tokens.
- **File names are read with comicinfo's `FilenameCleaner`**, cleaned first with the library's tags, exceptions, publishers and aliases (`Configuration.filenameCleaner`), so a raw Inbox name like `Saga_002 (Image) (2012) (digital)` reads as Saga 2, from Image, 2012. A series from a file name is in natural form (`The Sandman`).

### Removed

- **`Longbox.FilenameParser`** and **`Longbox.ParsedFilename`**, in favour of comicinfo's `FilenameCleaner`.
- **`Library.save()` always writes `version` and `created`**, as well as `updated` and `id`, and no other defaults.
- **Scans skip `Scripts/` folders at any depth**, as they already did hidden and `_longbox…` ones.
- **An unknown search field is an error** (`batman:year`), as the library format now says. A colon after anything but letters (`12:30`) is still text.

## [0.1.0] - 2026-12-02

### Added

- **Package scaffold**: the `LongboxKit` library and the `longbox` command-line tool.
- **`longbox` commands**: `init`, `scan`, `search`, `publishers`, `series`, `issues`, `lists` (`new`, `show`, `add`, `remove`, `move`, `delete`), `config` and `version`, each with `--library`. Search terms given as shell arguments keep their spaces (`SearchQuery(arguments:)`).
- **`Longbox.Configuration`**: a library's `_longbox.yml`. It reads the scripts' keys and the new ones (`id`, `name`, `organize`, `filename_template`, `content_roots`, `inbox_root`, `publishers_root`), each with its default, keeps keys it doesn't know, writes times as quoted ISO 8601 UTC strings, and turns an old `sync_destination` into an `archive` content root holding `Publishers/`.
- **`Longbox.Library`**: opens a library folder, or makes one as `init.rb` did (`_longbox.yml`, `Inbox/`, `Publishers/`, publishers learned from existing folders), and saves its settings, restamping `updated` and giving it an `id`. It finds each content root's folder and says whether it's reachable now.
- **`Longbox.ContentRootMarker`**: `refreshMarkersAndBackups()` writes `_longbox-content.yml` into each reachable content root that isn't the metadata root, and refreshes the copy of `_longbox.yml` and `_longbox/` in its `_longbox-backup/`.
- **`Longbox.Fingerprint`**: the SHA-256 of a file's first and last 64 KiB (or of the whole file, when it's small), so an issue can be found again after it's renamed or moved.
- **`Longbox.MetadataIdentifiers`**: an issue's Metron slug, Comic Vine id and Grand Comics Database id, read from its `Web` links.
- **`Longbox.FilenameParser`**: reads the series, volume, number, year, `[Publisher]` and `@Tags` from a file name, by `issues.rb`'s rules.
- **`Longbox.IssueDetails`**: what the library knows about one comic file: its root, path, size, modification time, fingerprint and format, and its details from its `ComicInfo.xml` (read with ComicBook.swift), or else from its file name, series folder and publisher folder.
- **`Longbox.IssueReference`**: the clues that point at one issue (root, path, size, fingerprint, metadata ids).
- **`Longbox.Index`**: the library's SQLite index of issue details, with FTS5 full-text search kept in step by triggers, and when each content root was last scanned. The command-line tools keep it in `$XDG_DATA_HOME/longbox/<library id>/index.sqlite3`.
- **`Library.scan(into:)`**: brings the index up to date with each reachable content root, reading only files whose size or modification time changed, removing rows of files that are gone, and leaving rows of unreachable roots alone. Hidden files, `_longbox…` and `Scripts/` are skipped.
- **`Longbox.SearchQuery`** and **`Index.search(_:readIssues:)`**: searches like `publisher:Image writer:"Kelly Sue" saga`. Text fields match case-insensitively anywhere in the value, `year`, `number` and `volume` exactly, and bare text matches the start of words in any full-text column. `artist` looks at the penciller, inker, colorist and cover artist; `read:yes|no` at reading progress; `missing:metadata` finds issues with no `ComicInfo.xml`. Results sort by publisher, series, volume, number (in natural order) and path.
- **`Longbox.PublisherSummary`** and **`Longbox.SeriesSummary`**: the publishers, and the series (by publisher and volume, with their first year), of a list of issues, with how many issues each has.
- **`Longbox.Slug`**: the file names of Lists, smart lists and progress files: accents dropped, lowercase, hyphenated, `untitled` when empty, numbered on a clash.
- **`Index.resolve(_:)`**: the issue a reference points at: by a metadata id, then by fingerprint and size, then by root and path, preferring the same path among several matches.
- **`Longbox.ReadingList`**: Lists, ordered lists of issue references in `_longbox/lists/<slug>.yml`. The library makes, finds (by name or slug), saves and deletes them; items can be added, moved and removed.
- **`Longbox.SmartList`**: saved searches in `_longbox/smart-lists/<slug>.yml`, and `Library.search(_:in:)`, which answers `read:` from the library's progress.
- **`Longbox.ProgressEntry`**: reading progress per issue in `_longbox/progress/<series-slug>.yml`: the last page viewed, the page count, and whether it's read (on reaching the last page, or when marked).
- **Favorites** in `_longbox/favorites.yml`: `Library.favorites()`, `isFavorite(_:)` and `setFavorite(_:_:)`.
- **`IssueReference.matches(_:)`**: whether a reference points at an issue.
- **Editing `_longbox.yml`** as `config.rb` did: `Configuration.add(_:to:)` and `remove(_:from:)` for `publishers`, `tags` and `exceptions` (squished, without repeats, sorted), `addPublisherAlias(_:for:)` and `removePublisherAlias(_:)`, `canonicalPublisher(_:)`, and `lines(forKey:)` to show any key.
- **`Library.location(of:)`**, **`issue(atFile:index:)`** and **`url(of:)`**: between a comic file and its content root and path.
- **`Library.defaultLocation()`**: the current folder if it's a library, else `$LONGBOX_LIBRARY`, else `~/Movies/Longbox`.
- **`doc/library-format.md`**: the library format that LongboxKit and the [longbox](https://github.com/veganstraightedge/longbox) gem both implement.

# Longbox.swift

Manage a library of comic books: organize, search, read lists, sync. A Swift library, `LongboxKit`, and a command-line tool, `longbox`.

A library is a plain folder of comic files. The comics and the `ComicInfo.xml` inside them are the truth; Longbox keeps its own state in plain YAML beside them, and an index it can always rebuild. The format is in [doc/library-format.md](doc/library-format.md). The [longbox](https://github.com/veganstraightedge/longbox) gem implements the same format, so either can open a library the other wrote.

It builds on [ComicInfo.swift](https://github.com/veganstraightedge/ComicInfo.swift) and [ComicBook.swift](https://github.com/veganstraightedge/ComicBook.swift).

## Installation

```swift
dependencies: [
  .package(url: "https://github.com/veganstraightedge/Longbox.swift.git", from: "0.8.0")
]
```

## Usage

```swift
import LongboxKit

let library = try Longbox.Library(at: URL(filePath: "/Users/me/Movies/Longbox"))
let index = try Longbox.Index(at: Longbox.Index.defaultURL(libraryID: library.id))
try library.scan(into: index)

let issues = try library.search(Longbox.SearchQuery(#"publisher:Image writer:"Brian K" read:no"#), in: index)

var list = try library.createReadingList(named: "Summer Reading")
list.items.append(issues[0].reference)
try library.save(&list)
```

- A library has one **metadata root** (`_longbox.yml` and `_longbox/`) and one or more **content roots** (the comic files). `_longbox.yml` from the scripts era, with `sync_destination`, is migrated on load.
- The **index** is SQLite with FTS5. A scan reads only changed files and keeps the rows of content roots that aren't reachable, so a library can be searched with its drive unplugged.
- **Issue details** come from each comic's `ComicInfo.xml`, or else its file and folder names.
- **Lists**, **smart lists**, **favorites** and **reading progress** are YAML files in `_longbox/`. They point at issues by metadata id, fingerprint, and path, so they survive renames and moves.
- **Organizing** moves issues into `Publishers/<Publisher>/<Series>/` with names from `filename_template`. Moves into a content root that's offline, and metadata edits made while it is, wait in `_longbox/pending/` until it's back.
- **Cleaning**, **importing**, **doctor** and **sync** port the scripts' `issues.rb`, `repackage.rb`, `library.rb` and `sync.rb` to library code, with no shelling out, so they work on iOS too.

## Serving a library over OPDS

The `LongboxServer` library serves a library as an OPDS catalog, so readers such as Panels and Chunky can browse it, download comics and stream their pages. It's a separate product, so apps that only need `LongboxKit` don't take on an HTTP server.

```swift
import LongboxServer

let server = OPDSServer(library: library, index: index)
try await OPDSService(server: server, bind: "0.0.0.0", port: 8080).run()
```

- OPDS 1.2 (Atom) is under `/opds`, OPDS 2.0 (JSON) under `/opds/v2`, with publishers, series, Lists, Recently Added and search, 50 issues a page, and a Read facet.
- Issue files, covers and pages are at `/opds/issues/<fingerprint>/file/<file name>`, `/cover` and `/pages/<n>?width=`. Streaming a page records it as reading progress.
- It listens on 127.0.0.1:8080 unless told otherwise. With a user and password (or `LONGBOX_USER` and `LONGBOX_PASSWORD`), it asks for HTTP Basic auth.

## Command-line tool

```sh
longbox init [PATH]
longbox scan [--no-covers]
longbox search QUERY…
longbox publishers | series | issues [QUERY…]
longbox lists [new NAME | show NAME | add NAME FILE… | remove NAME INDEX | move NAME FROM TO | delete NAME | import FILE.cbl [--name NAME] | export NAME FILE.cbl]
longbox smart-lists [new NAME QUERY… | show NAME | delete NAME]
longbox favorites [add|remove FILE…]
longbox edit FILE… --set Element=Value…
longbox metadata fetch|apply FILE… [--match ID] [--offline]
longbox sources [list | add NAME --folder PATH | add NAME --opds URL | remove NAME | browse NAME [GROUP_ID] [--cursor C] | search QUERY… | download SOURCE ITEM_ID…]
longbox organize [--dry-run]
longbox import FILE… [--move]
longbox watch DIR [--move] [--interval SECONDS]
longbox in-progress
longbox clean [--dry-run]
longbox doctor [--deep]
longbox pending [apply]
longbox sync DESTINATION
longbox serve [--bind ADDRESS] [--port PORT] [--user USER --password PASSWORD]
longbox config [KEY [add|remove VALUE…]]
longbox version
```

Every command that works on a library takes `--library PATH`. Without it, it's the current folder if that's a library, else `$LONGBOX_LIBRARY`, else `~/Movies/Longbox`. The index lives in `$XDG_DATA_HOME/longbox/<library id>/` (by default `~/.local/share/longbox/`).

## Requirements

- Swift 6.4+
- macOS 27+ or iOS 27+

## Development

```sh
script/test       # swift test
script/lint       # swift format lint --strict
script/format     # swift format --in-place
script/build      # swift build
script/fixtures   # rebuild the test comics (Ruby, needs zip)
```

## License

MIT. See [LICENSE.md](LICENSE.md).

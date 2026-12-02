# Longbox.swift

Manage a library of comic books: organize, search, read lists, sync. A Swift library, `LongboxKit`, and a command-line tool, `longbox`.

A library is a plain folder of comic files. The comics and the `ComicInfo.xml` inside them are the truth; Longbox keeps its own state in plain YAML beside them, and an index it can always rebuild. The format is in [doc/library-format.md](doc/library-format.md). The [longbox](https://github.com/veganstraightedge/longbox) gem implements the same format, so either can open a library the other wrote.

It builds on [ComicInfo.swift](https://github.com/veganstraightedge/ComicInfo.swift) and [ComicBook.swift](https://github.com/veganstraightedge/ComicBook.swift).

## Installation

```swift
dependencies: [
  .package(url: "https://github.com/veganstraightedge/Longbox.swift.git", from: "0.1.0")
]
```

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

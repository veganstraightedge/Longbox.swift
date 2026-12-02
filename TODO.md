# TODO

## TODO

- Organizer: dry run, publisher aliases, skip existing destinations, pending moves for unreachable roots.
- Import, clean, pending (queue, apply, conflicts), doctor, sync.
- CLI commands `organize`, `import`, `clean`, `doctor`, `pending`, `sync`.
- Cover thumbnails (`covers/<fingerprint>.jpg` beside the index).

## Decisions to review

- The test comics in `Tests/LongboxKitTests/Fixtures/library/` are made by `script/fixtures` (Ruby, using `zip`), and committed. The `.cbr` is copied from the comicbook gem's fixtures.
- Types live in a `Longbox` namespace enum (`Longbox.Library`, `Longbox.Index`, …), as ComicInfo.swift does with `ComicInfo`. `LongboxError` and `SQLiteError` are top-level, as `ComicInfoError` is.
- `Configuration` keeps the whole `_longbox.yml` as a Yams node tree, so unknown keys, their order and their style survive a write. Times are written as single-quoted strings; other strings are quoted only when YAML would read them as something else.
- `content_roots` is only written when set (or migrated); a library that has never set it keeps relying on the default.
- A content root is reachable when its folder exists. Volume UUIDs and security-scoped bookmarks are left to the app.
- The full-text index is kept in step with `issues` by SQLite triggers (`issues_after_insert`, `…_delete`, `…_update`), which the spec's schema doesn't list.
- Bare search text is an FTS5 phrase with a prefix match on its last word (`"fall in lo"*`), so `sag` finds Saga. Text fields use `LIKE` (case-insensitive for ASCII only, as SQLite's `LIKE` is), with `%` and `_` escaped.
- A query word is a field term when the text before its first colon is ASCII letters; an unknown field is an error (per the format's clarifications), and a colon after anything else (`12:30`) is text. `read:` takes only yes/no and `missing:` only metadata.
- Search results with no publisher (or series, volume, number) sort first, as an empty string.
- Issue details fall back per field: ComicInfo.xml, then the file name, then the folders. The file name is read as `cleaner.parse(cleaner.clean(name))` with the library's rules, so raw Inbox names parse too, and its series comes back in natural form (`The Sandman`). The series from a series folder is taken literally, as the spec says (`Sandman, The`), not naturalized.
- `@Tags` are taken out of the cleaned name before `parse`, since `parse` would leave them in the series.
- `tags` in the index holds the file name's `@Tags` (ComicInfo.Issue has no Tags element), comma-separated.
- `page_count` falls back to counting the archive's pages when ComicInfo.xml has no PageCount.
- Progress files are named by the slug of the issue's series alone (not its volume); issues with no series go in `untitled.yml`.
- Two issue references "match" (for progress and favorites) when they share a metadata id, a fingerprint and size, or a root and path.
- `longbox config` adds and removes values as `config.rb` did: squished, without repeats, sorted by code point.
- `longbox search`, `issues`, `lists show` print full file paths, one per line, like `grep.rb`.

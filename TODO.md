# TODO

## TODO

- Library model: open, create and save `_longbox.yml`, content roots, markers and backups.
- Scan and index: SQLite with FTS5, issue details, fingerprints, metadata ids.
- Search query parser and search; publishers, series and issues listings.
- Lists, smart lists, favorites, progress, slugs, references and resolving them.
- Organizer, import, clean, pending, doctor, sync.
- CLI commands for each of the above.

## Decisions to review

- The test comics in `Tests/LongboxKitTests/Fixtures/library/` are made by `script/fixtures` (Ruby, using `zip`), and committed. The `.cbr` is copied from the comicbook gem's fixtures.

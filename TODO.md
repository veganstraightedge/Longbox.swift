# TODO

## TODO

- `longbox serve` (OPDS) is left out of the Swift CLI for now.

## Decisions to review

- The test comics in `Tests/LongboxKitTests/Fixtures/library/` are made by `script/fixtures` (Ruby, using `zip`), and committed. The `.cbr` is copied from the comicbook gem's fixtures.
- Types live in a `Longbox` namespace enum (`Longbox.Library`, `Longbox.Index`, …), as ComicInfo.swift does with `ComicInfo`. `LongboxError` and `SQLiteError` are top-level, as `ComicInfoError` is.
- `Configuration` keeps the whole `_longbox.yml` as a Yams node tree, so unknown keys, their order and their style survive a write. Times are written as single-quoted strings; other strings are quoted only when YAML would read them as something else.
- `content_roots` is only written when set (or migrated); a library that has never set it keeps relying on the default.
- A content root is reachable when its folder exists. Volume UUIDs and security-scoped bookmarks are left to the app.
- The full-text index is kept in step with `issues` by SQLite triggers (`issues_after_insert`, `…_delete`, `…_update`), which the spec's schema doesn't list.
- Each bare search word is its own FTS5 prefix term (all must match), so `sag` finds Saga. A quoted bare phrase (`"fall in lo"`) stays one phrase, with a prefix match on its last word. Text fields use `LIKE` (case-insensitive for ASCII only, as SQLite's `LIKE` is), with `%` and `_` escaped.
- A query word is a field term when the text before its first colon is ASCII letters; an unknown field is an error (per the format's clarifications), and a colon after anything else (`12:30`) is text. `read:` takes only yes/no and `missing:` only metadata.
- Search results with no publisher (or series, volume, number) sort first, as an empty string.
- Issue details fall back per field: ComicInfo.xml, then the file name, then the folders. The file name is read as `cleaner.parse(cleaner.clean(name))` with the library's rules, so raw Inbox names parse too, and its series comes back in natural form (`The Sandman`). The series from a series folder is taken literally, as the spec says (`Sandman, The`), not naturalized.
- `@Tags` are taken out of the cleaned name before `parse`, since `parse` would leave them in the series.
- `tags` in the index holds the file name's `@Tags`, with the `@`, space-separated (per the format's clarifications).
- `page_count` falls back to counting the archive's pages when ComicInfo.xml has no PageCount.
- Progress files are named by the slug of the issue's series alone (not its volume); issues with no series go in `untitled.yml`.
- Two issue references "match" (for progress and favorites) when they share a metadata id, a fingerprint and size, or a root and path.
- `longbox config` adds and removes values as `config.rb` did: squished, without repeats, sorted by code point.
- `longbox search`, `issues`, `lists show` print full file paths, one per line, like `grep.rb`.
- Organizer: the series folder's year is the earliest year of indexed issues with the same series and volume (any publisher). The file keeps its extension as it is. An issue with a series but no publisher goes to `Inbox/<Series folder>/` (so `broken.cbz` becomes `Inbox/broken/broken.cbz`). Destinations already in the index or already planned in the same run count as taken. A publisher's `/` and `:` become `-` in its folder name.
- When organizing would move a file into an unreachable root, the pending move's destination is the content root id and path; the file's own root being offline skips it (reported).
- Pending changes are applied oldest first; ties broken by id. A change whose issue can't be resolved is a conflict (`missing`), not dropped. An edit's fingerprint is compared with the file on disk; a move's destination that exists on disk is a conflict.
- Applying an edit edits ComicInfo.xml in place with AEXML (as the Ruby side does). Any valid XML element name can be changed; whole-number elements (Year, Month, Day, Volume, Count, AlternateCount, PageCount) must be numbers. Changes are applied in element-name order, so new elements are appended alphabetically. AEXML rewrites the XML declaration and indentation.
- Converting on write puts the original in the Trash by default; `OriginalsDisposal.folder` (used by tests) moves it to a folder instead, and the Trash falls back to `_longbox/originals/` where it fails.
- `longbox import` converts `.cbr`, `.cba`, `.pdf` and `.epub` to `.cbz` (via ComicBook extract and archive); with `--move`, the original is deleted after a conversion. It then organizes when `organize` is on. `longbox pending apply` organizes after applying anything.
- `clean` renames only within `Inbox/` of the inbox root, at any depth; names that would clash are all left alone and reported (`issues.rb` renamed regardless).
- `doctor` "unreadable" means ComicBook can't list the archive's pages; it opens every archive in reachable roots.
- Sync: a file is copied when missing at the destination, or when size or modification time (to the millisecond) differ; its modification time is copied too. The destination's `_longbox.yml` is the source's with `content_roots` rewritten (`.` for the metadata root, the root id for the others). `last_synced` is stamped before copying, so the copy carries it. The metadata root is copied whole (except hidden files); other roots skip their `_longbox-content.yml` and `_longbox-backup/`. A destination inside the library is refused.
- Stored paths are updated only where a reference's root and path were exactly the moved issue's (not by metadata id, which a duplicate can share). They're updated after each move, rereading every List; batch them if organizing a big library turns out slow.
- A folder counts as left empty when it holds nothing but hidden files (such as `.DS_Store`), which are removed with it.
- Publisher learning trusts an issue's own publisher when it came from ComicInfo.xml, sits in that publisher's folder, or is a known publisher or alias; a file-name `[Bracket]` that's none of these is ignored. A learned series folder is matched in any case, but the new file's folder keeps the case the template gives (`sandman, The v02 (1989)`); on a case-insensitive volume that's the same folder.
- New CLI commands not in the spec: `smart-lists`, `favorites`, `edit FILE… --set Element=Value`. `edit` queues each edit, then applies every pending change whose roots are reachable (so it also applies older queued ones).
- Metadata: `fetch` fetches full details for each online source's best match only (`--limit N` for more), since ComicInfoLocal matches only kept issue details, not kept searches. Match ids are ComicInfoLocal's (`metron-31660`). `apply` without `--offline` fetches first, then takes `--match` or the best kept match. The query is the issue's series, number, volume, year and publisher. The online path (`fetch` against the live APIs) has no tests, as tests don't use the network; the cache path is tested with ComicInfoLocal's recorded `raw/` fixtures.
- Credentials file keys are `metron_token` and `comic_vine_api_key`; the file is refused when any group or other permission bit is set. The CLI user agent is `Longbox/<version>`.
- Sources: only `kind: folder` exists so far; other kinds in `sources.yml` are skipped. A relative `root` is relative to the metadata root; `longbox sources add` stores an absolute path. Source names are matched in any case and must be unique. `sources download` takes item ids as `sources search` prints them and builds the item from its id (enough for a folder source). Downloads are imported with `move`, then organized when `organize` is on. `sources add` is a CLI addition not in the coordinator's list.
- Covers are made during scan for every comic (new, changed or unchanged) whose `covers/<fingerprint>.jpg` is missing; a comic whose cover can't be read gets none and is tried again on the next scan. Covers of files gone from the library aren't removed.
- The derived id hashes the metadata root's `URL.standardizedFileURL.path` (no trailing slash, symlinks not resolved), as UTF-8. Writers of `_longbox.yml`: `init`, `config` changes, `sync` (stamping `last_synced`), and any `Library.save()` a caller makes; organize doesn't add learned publishers to the `publishers` list.
- Test fixtures use only `/Volumes/LongboxSpecNeverMounted/…` for offline roots, so a test scan can never write a marker or backup onto a real drive. Side effect of the derived id: a library whose `id` was never written gets a new id, and so a new index, if its folder moves; it keeps the old one once any setting has been saved.

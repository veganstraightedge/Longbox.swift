//
// OPDSMediaTypes.swift
// LongboxServer
//

/// The media types comic files are served as, by extension.
enum OPDSMediaTypes {
  static let byExtension: [String: String] = [
    "cb7": "application/x-cb7",
    "cba": "application/x-cba",
    "cbr": "application/vnd.comicbook-rar",
    "cbt": "application/x-cbt",
    "cbz": "application/vnd.comicbook+zip",
    "epub": "application/epub+zip",
    "pdf": "application/pdf",
  ]

  /// The media type of a file with `fileExtension`, or `application/octet-stream`.
  static func type(forExtension fileExtension: String) -> String {
    byExtension[fileExtension.lowercased()] ?? "application/octet-stream"
  }
}

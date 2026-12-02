//
// ComicInfoWriter.swift
// LongboxKit
//

import AEXML
import ComicBook
import Foundation

extension Longbox {
  /// Writes changes into the `ComicInfo.xml` inside a comic file.
  ///
  /// The XML is edited in place, so elements Longbox doesn't model are kept: a changed element keeps
  /// its place, a new one goes at the end, and an emptied one is removed.
  public enum ComicInfoWriter {
    /// The elements whose values are whole numbers.
    static let integerElements: Set<String> = [
      "AlternateCount", "Count", "Day", "Month", "PageCount", "Volume", "Year",
    ]

    /// The text of `xml`, a `ComicInfo.xml` (or nil for none), with `changes` made: element names
    /// and their new values, where an empty value removes the element.
    ///
    /// - Throws: ``LongboxError/unknownElement(_:)`` for a name that can't be an XML element, and
    ///   ``LongboxError/invalidValue(_:_:)`` for a whole-number element given anything else.
    public static func applying(_ changes: [String: String], toXML xml: String?) throws -> String {
      let document = AEXMLDocument()
      if let xml, let data = xml.data(using: .utf8), !xml.isEmpty {
        try document.loadXML(data)
      }
      let root = document.children.first ?? document.addChild(name: "ComicInfo")

      for element in changes.keys.sorted() {
        let value = changes[element] ?? ""
        guard element.wholeMatch(of: /[A-Za-z_][A-Za-z0-9_.\-]*/) != nil else {
          throw LongboxError.unknownElement(element)
        }
        if integerElements.contains(element), !value.isEmpty, Int(value) == nil {
          throw LongboxError.invalidValue(element, value)
        }

        let existing = root.children.first { $0.name == element }
        if value.isEmpty {
          existing?.removeFromParent()
        } else if let existing {
          existing.value = value
        } else {
          root.addChild(name: element, value: value)
        }
      }
      return document.xml
    }

    /// Writes `changes` into the `ComicInfo.xml` of the comic `file`, and returns the file written.
    ///
    /// A `.cbz`, `.cb7` or `.cbt` is rewritten in place. Any other format can't be written, so it's
    /// converted: a `.cbz` with the same name is written beside it, and the original goes to
    /// `originals`.
    @discardableResult
    public static func write(_ changes: [String: String], to file: URL, originals: OriginalsDisposal) throws -> URL {
      let comic = try ComicBook(path: file.path)
      let workFolder = FileManager.default.temporaryDirectory.appending(path: "longbox-\(UUID().uuidString)")
      defer { try? FileManager.default.removeItem(at: workFolder) }
      let pages = workFolder.appending(path: "comic.cb")
      try comic.extract(options: ComicBook.ExtractOptions(to: pages.path))

      let infoFile = try comicInfoFile(in: pages)
      let existing = try? String(contentsOf: infoFile, encoding: .utf8)
      try applying(changes, toXML: existing).write(to: infoFile, atomically: true, encoding: .utf8)

      let fileExtension = file.pathExtension.lowercased()
      let isWritable = IssueDetails.writableExtensions.contains(fileExtension)
      let destination = isWritable ? file : file.deletingPathExtension().appendingPathExtension("cbz")
      guard isWritable || !FileManager.default.fileExists(atPath: destination.path) else {
        throw LongboxError.destinationExists(destination.path)
      }

      let sidecar = file.deletingLastPathComponent()
        .appending(path: ".longbox-write-\(UUID().uuidString).\(destination.pathExtension)")
      try ComicBook.archive(pages.path, options: ComicBook.ArchiveOptions(to: sidecar.path, contents: .all))

      if isWritable {
        _ = try FileManager.default.replaceItemAt(destination, withItemAt: sidecar)
      } else {
        try originals.dispose(of: file)
        try FileManager.default.moveItem(at: sidecar, to: destination)
      }
      return destination
    }

    /// The `ComicInfo.xml` in an extracted comic, in any case, or where a new one goes.
    private static func comicInfoFile(in folder: URL) throws -> URL {
      let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
      let name = names.first { $0.lowercased() == "comicinfo.xml" } ?? "ComicInfo.xml"
      return folder.appending(path: name)
    }
  }
}

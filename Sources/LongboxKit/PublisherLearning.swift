//
// PublisherLearning.swift
// LongboxKit
//

import Foundation

extension Longbox {
  /// Works out the publisher organizing files an issue under, as the scripts' `auto_publishers.rb`
  /// and `publishers.rb` did.
  public struct PublisherLearning: Sendable {
    /// Series folder names, lowercase, and the publisher folders they're already in.
    private let publishersBySeriesFolder: [String: String]
    private let template: String
    /// Every known publisher name and alias, lowercase, with its canonical name, longest first.
    private let knownNames: [(name: String, canonical: String)]

    /// Learns from where `issues` already are in `Publishers/`, and the publishers and aliases in
    /// `configuration`.
    public init(issues: [IssueDetails], configuration: Configuration) {
      var learned: [String: String] = [:]
      for issue in issues {
        let folders = issue.path.split(separator: "/").dropLast().map(String.init)
        guard folders.count >= 3, folders[0] == Library.publishersFolderName else { continue }
        learned[folders[folders.count - 1].lowercased()] = folders[1]
      }
      publishersBySeriesFolder = learned
      template = configuration.filenameTemplate

      var names: [(name: String, canonical: String)] = configuration.publishers.map { ($0, $0) }
      for (canonical, aliases) in configuration.publisherAliases {
        names.append((canonical, canonical))
        names.append(contentsOf: aliases.map { ($0, canonical) })
      }
      knownNames = names.sorted { $0.name.count > $1.name.count }
    }

    /// The publisher to file `issue` under, or nil to leave it in `Inbox/`.
    ///
    /// Its own publisher, by canonical name, when it came from ComicInfo.xml or its publisher folder,
    /// or is a known publisher. Otherwise the publisher whose folder already holds its series folder
    /// (in any case), then a known publisher or alias found as a whole word in its file name. An
    /// unknown `[Bracket]` in a file name doesn't make a new publisher.
    public func publisher(for issue: IssueDetails, firstYear: Int?) -> String? {
      if let publisher = issue.publisher, !publisher.isEmpty {
        if let known = canonicalName(of: publisher) { return known }
        let isInItsFolder = issue.path.hasPrefix("\(Library.publishersFolderName)/\(publisher)/")
        if issue.metadataSource == .comicInfo || isInItsFolder { return publisher }
      }

      let folder = Organizer.seriesFolder(of: issue, template: template, firstYear: firstYear).lowercased()
      if let learned = publishersBySeriesFolder[folder] { return learned }

      let name = ((issue.path as NSString).lastPathComponent as NSString).deletingPathExtension
      return knownNames.first { Self.containsWholeWord($0.name, in: name) }?.canonical
    }

    private func canonicalName(of publisher: String) -> String? {
      knownNames.first { $0.name.lowercased() == publisher.lowercased() }?.canonical
    }

    /// Whether `word` is in `text`, in any case, with no letter or digit right before or after it.
    private static func containsWholeWord(_ word: String, in text: String) -> Bool {
      var searchStart = text.startIndex
      while let range = text.range(of: word, options: .caseInsensitive, range: searchStart..<text.endIndex) {
        let before = range.lowerBound == text.startIndex ? nil : text[text.index(before: range.lowerBound)]
        let after = range.upperBound == text.endIndex ? nil : text[range.upperBound]
        let isBoundary = { (character: Character?) in character.map { !$0.isLetter && !$0.isNumber } ?? true }
        if isBoundary(before), isBoundary(after) { return true }
        searchStart = range.upperBound
      }
      return false
    }
  }
}

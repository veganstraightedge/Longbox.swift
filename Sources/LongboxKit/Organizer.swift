//
// Organizer.swift
// LongboxKit
//

import ComicInfo
import Foundation

extension Longbox {
  /// Where organizing puts an issue: `Publishers/<Publisher>/<Series folder>/<file name>`.
  public enum Organizer {
    /// The file name `template` gives `issue`, without an extension.
    public static func filename(of issue: IssueDetails, template: String) -> String {
      comicInfoIssue(issue).filename(template: template)
    }

    /// The series folder for `issue`: the file name with the issue number left out, and the year
    /// of the first issue in its series and volume.
    public static func seriesFolder(of issue: IssueDetails, template: String, firstYear: Int?) -> String {
      let withoutNumber = template.replacing(/\{number(:\d+)?\}/, with: "")
      var first = issue
      first.year = firstYear ?? issue.year
      return comicInfoIssue(first).filename(template: withoutNumber)
    }

    /// The content root and path organizing puts `issue` at, or nil when it has no series.
    ///
    /// An issue with a publisher goes in `Publishers/<Publisher>/` of the publishers root, by the
    /// publisher's canonical name; one without stays in `Inbox/` of the inbox root, in its series folder.
    public static func destination(
      of issue: IssueDetails, configuration: Configuration, firstYear: Int?
    ) -> IssueReference? {
      guard issue.series?.isEmpty == false else { return nil }
      let template = configuration.filenameTemplate
      let name = filename(of: issue, template: template)
      let folder = seriesFolder(of: issue, template: template, firstYear: firstYear)
      let file = name + "." + (issue.path as NSString).pathExtension

      if let publisher = issue.publisher, !publisher.isEmpty {
        let canonical = safeFolderName(configuration.canonicalPublisher(publisher))
        return IssueReference(
          root: configuration.publishersRoot,
          path: [Library.publishersFolderName, canonical, folder, file].joined(separator: "/"))
      }
      return IssueReference(
        root: configuration.inboxRoot, path: [Library.inboxFolderName, folder, file].joined(separator: "/"))
    }

    private static func comicInfoIssue(_ issue: IssueDetails) -> ComicInfo.Issue {
      ComicInfo.Issue(
        number: issue.number, publisher: issue.publisher, series: issue.series, title: issue.title,
        volume: issue.volume, year: issue.year)
    }

    private static func safeFolderName(_ name: String) -> String {
      name.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-")
    }
  }
}

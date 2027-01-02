/// The one place where the core and `ShadowfaxReports` meet and that isn't public: gathering a report. Nothing an
/// extension can do depends on it.
package extension Shadowfax {
    /// `draft`, and after it what every listed extension puts into a report, in the order they are listed. Nothing is
    /// added where the second lock has not opened.
    func reportDraft(startingWith draft: ReportDraft) -> ReportDraft {
        var draft = draft
        guard mayStart else { return draft }
        for one in extensions {
            one.collect(into: &draft)
        }
        return draft
    }

    /// Whether the app stays live behind the menu at its lowest height, as a menu that opens now would have it.
    var isLiveBehindMenu: Bool {
        isLiveBehind
    }
}

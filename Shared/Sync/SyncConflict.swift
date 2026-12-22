import Foundation

struct SyncConflict: Identifiable, Hashable, Sendable {
    enum Choice: Sendable { case keepCurrent, keepOther, combine }

    let original: URL
    let other: URL
    let isVersion: Bool
    let currentText: String
    let otherText: String

    var id: URL { other }
    var canCombine: Bool { original.pathExtension == "md" }

    // Readora's own names never contain a space, so "manifest 2.json" can only be a duplicate made by a sync conflict.
    static func originalName(of name: String) -> String? {
        guard let space = name.firstIndex(of: " "), let dot = name.lastIndex(of: "."), space < dot else { return nil }
        let stem = String(name[..<space])
        let isOurs = stem == "manifest" || stem.hasPrefix("progress-") || UUID(uuidString: stem) != nil || JournalDay(name: stem) != nil
        return isOurs ? stem + name[dot...] : nil
    }
}

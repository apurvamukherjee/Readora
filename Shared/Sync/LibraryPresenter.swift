import Foundation

final class LibraryPresenter: NSObject, NSFilePresenter, Sendable {
    private let root: URL
    private let queue = OperationQueue()
    private let onChange: @Sendable () -> Void

    init(root: URL, onChange: @escaping @Sendable () -> Void) {
        self.root = root
        self.onChange = onChange
        super.init()
        queue.maxConcurrentOperationCount = 1
    }

    var presentedItemURL: URL? { root }
    var presentedItemOperationQueue: OperationQueue { queue }

    func presentedItemDidChange() { onChange() }
    func presentedSubitemDidChange(at url: URL) { onChange() }
    func presentedSubitemDidAppear(at url: URL) { onChange() }
    func presentedSubitem(at url: URL, didGain version: NSFileVersion) { onChange() }
}

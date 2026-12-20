import AppKit
import Foundation
import Combine

@MainActor
final class FolderPreviewViewModel: ObservableObject {
    @Published var folderURL: URL?
    @Published var summary: FolderSummary?
    @Published var sizeResult: FolderSizeResult?
    @Published var isCalculatingSize = false
    @Published var isLoading = false
    @Published var error: FolderScanError?

    @Published var viewMode: ViewMode
    @Published var sortOption: SortOption = .name
    @Published var sortAscending = true
    @Published var searchText = ""
    @Published var showHiddenFiles: Bool

    @Published var selectedItemID: URL?
    @Published var readmeContent: String?
    @Published var isReadmeExpanded = false
    @Published var copiedMessage: String?

    private let settings: FolderPeekSettings
    private var scanTask: Task<Void, Never>?
    private var sizeTask: Task<Void, Never>?
    private var readmeTask: Task<Void, Never>?
    private var feedbackTask: Task<Void, Never>?

    init(settings: FolderPeekSettings = FolderPeekSettings()) {
        self.settings = settings
        self.viewMode = settings.defaultViewMode
        self.showHiddenFiles = settings.showHiddenFilesByDefault
    }

    var selectedItem: FolderItem? {
        guard let selectedItemID, let items = summary?.items else { return nil }
        return items.first(where: { $0.id == selectedItemID })
    }

    var filteredAndSortedItems: [FolderItem] {
        guard let items = summary?.items else { return [] }

        let trimmedQuery = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        let filtered = items.filter { item in
            if !showHiddenFiles && item.isHidden {
                return false
            }
            if !trimmedQuery.isEmpty {
                return item.name.localizedCaseInsensitiveContains(trimmedQuery)
            }
            return true
        }

        return filtered.sorted { lhs, rhs in
            // Always pin folders to the top regardless of sort option.
            if lhs.isFolderPinned != rhs.isFolderPinned {
                return lhs.isFolderPinned
            }

            let comparison: ComparisonResult
            switch sortOption {
            case .name:
                comparison = lhs.name.localizedStandardCompare(rhs.name)
            case .size:
                let lSize = lhs.fileSize ?? -1
                let rSize = rhs.fileSize ?? -1
                if lSize == rSize {
                    comparison = lhs.name.localizedStandardCompare(rhs.name)
                } else {
                    comparison = lSize < rSize ? .orderedAscending : .orderedDescending
                }
            case .dateModified:
                let lDate = lhs.modifiedDate ?? .distantPast
                let rDate = rhs.modifiedDate ?? .distantPast
                if lDate == rDate {
                    comparison = lhs.name.localizedStandardCompare(rhs.name)
                } else {
                    comparison = lDate < rDate ? .orderedAscending : .orderedDescending
                }
            case .kind:
                let kindCmp = lhs.kindDescription.localizedStandardCompare(rhs.kindDescription)
                if kindCmp == .orderedSame {
                    comparison = lhs.name.localizedStandardCompare(rhs.name)
                } else {
                    comparison = kindCmp
                }
            }

            if sortAscending {
                return comparison == .orderedAscending
            } else {
                return comparison == .orderedDescending
            }
        }
    }

    var visibleItemCount: Int {
        filteredAndSortedItems.count
    }

    func load(url: URL) async {
        cancelAll()

        self.folderURL = url
        self.summary = nil
        self.sizeResult = nil
        self.error = nil
        self.selectedItemID = nil
        self.readmeContent = nil
        self.isReadmeExpanded = false
        self.isLoading = true

        // Refresh defaults from shared App Group settings on each preview invocation.
        let latestSettings = FolderPeekSettings()
        self.viewMode = latestSettings.defaultViewMode
        self.showHiddenFiles = latestSettings.showHiddenFilesByDefault

        let task = Task { [weak self] in
            let result = await FolderScanner.scanTopLevel(at: url)
            guard let self, !Task.isCancelled else { return }

            self.isLoading = false
            switch result {
            case .success(let summary):
                self.summary = summary
                self.startBackgroundSizeCalculation(
                    for: url,
                    maxDepth: latestSettings.maxScanDepth,
                    maxItems: latestSettings.maxItemCount
                )
                if let readmeURL = summary.readmeURL {
                    self.startReadmeLoad(at: readmeURL)
                }
            case .failure(let scanError):
                self.error = scanError
            }
        }
        self.scanTask = task
        await task.value
    }

    func cancelAll() {
        scanTask?.cancel()
        scanTask = nil
        sizeTask?.cancel()
        sizeTask = nil
        readmeTask?.cancel()
        readmeTask = nil
        isCalculatingSize = false
    }

    func copyPath(_ url: URL) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(url.path, forType: .string)

        copiedMessage = "Copied path"
        feedbackTask?.cancel()
        feedbackTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            guard let self, !Task.isCancelled else { return }
            self.copiedMessage = nil
        }
    }

    func revealInFinder(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    private func startBackgroundSizeCalculation(for url: URL, maxDepth: Int, maxItems: Int) {
        isCalculatingSize = true
        sizeTask = Task { [weak self] in
            let result = await FolderScanner.calculateTotalSize(
                at: url,
                maxDepth: maxDepth,
                maxItems: maxItems
            )
            guard let self, !Task.isCancelled else { return }
            self.sizeResult = result
            self.isCalculatingSize = false
        }
    }

    private func startReadmeLoad(at url: URL) {
        readmeTask = Task { [weak self] in
            let text = await FolderScanner.loadReadmeSnippet(at: url)
            guard let self, !Task.isCancelled else { return }
            self.readmeContent = text
        }
    }
}

import Foundation
import Combine

/// Display mode for folder contents inside the Quick Look preview.
enum ViewMode: String, CaseIterable, Identifiable, Sendable {
    case list
    case grid

    var id: String { rawValue }

    var title: String {
        switch self {
        case .list: return "List"
        case .grid: return "Grid"
        }
    }

    var systemImage: String {
        switch self {
        case .list: return "list.bullet"
        case .grid: return "square.grid.2x2"
        }
    }
}

/// Sort criteria for items in the folder preview.
enum SortOption: String, CaseIterable, Identifiable, Sendable {
    case name
    case size
    case dateModified
    case kind

    var id: String { rawValue }

    var title: String {
        switch self {
        case .name: return "Name"
        case .size: return "Size"
        case .dateModified: return "Date Modified"
        case .kind: return "Kind"
        }
    }
}

/// Shared settings persisted via App Group UserDefaults between FolderPeek and FolderPeekExtension.
final class FolderPeekSettings: ObservableObject {
    static var appGroupID: String {
        if let id = Bundle.main.object(forInfoDictionaryKey: "FolderPeekAppGroupID") as? String, !id.isEmpty {
            return id
        }
        return "com.folderpeek.shared"
    }

    private enum Keys {
        static let defaultViewMode = "defaultViewMode"
        static let maxScanDepth = "maxScanDepth"
        static let maxItemCount = "maxItemCount"
        static let showHiddenFilesByDefault = "showHiddenFilesByDefault"
    }

    private let defaults: UserDefaults

    @Published var defaultViewMode: ViewMode {
        didSet { defaults.set(defaultViewMode.rawValue, forKey: Keys.defaultViewMode) }
    }

    @Published var maxScanDepth: Int {
        didSet {
            let clamped = min(max(maxScanDepth, 1), 10)
            if clamped != maxScanDepth { maxScanDepth = clamped; return }
            defaults.set(clamped, forKey: Keys.maxScanDepth)
        }
    }

    @Published var maxItemCount: Int {
        didSet {
            let clamped = min(max(maxItemCount, 500), 25_000)
            if clamped != maxItemCount { maxItemCount = clamped; return }
            defaults.set(clamped, forKey: Keys.maxItemCount)
        }
    }

    @Published var showHiddenFilesByDefault: Bool {
        didSet { defaults.set(showHiddenFilesByDefault, forKey: Keys.showHiddenFilesByDefault) }
    }

    init(defaults: UserDefaults? = UserDefaults(suiteName: FolderPeekSettings.appGroupID)) {
        let store = defaults ?? .standard
        self.defaults = store

        if let rawMode = store.string(forKey: Keys.defaultViewMode),
           let mode = ViewMode(rawValue: rawMode) {
            self.defaultViewMode = mode
        } else {
            self.defaultViewMode = .list
        }

        let storedDepth = store.integer(forKey: Keys.maxScanDepth)
        self.maxScanDepth = storedDepth > 0 ? min(max(storedDepth, 1), 10) : 4

        let storedCap = store.integer(forKey: Keys.maxItemCount)
        self.maxItemCount = storedCap >= 500 ? min(storedCap, 25_000) : 5_000

        self.showHiddenFilesByDefault = store.bool(forKey: Keys.showHiddenFilesByDefault)
    }
}

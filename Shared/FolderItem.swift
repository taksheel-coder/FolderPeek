import Foundation

/// Represents a single top-level entry inside a previewed folder.
struct FolderItem: Identifiable, Hashable, Sendable {
    var id: URL { url }

    let url: URL
    let name: String
    let isDirectory: Bool
    let isPackage: Bool
    let isHidden: Bool
    let fileSize: Int64?
    let modifiedDate: Date?
    let kindDescription: String
    let posixPermissions: Int?

    /// True when the item should be treated as a navigable folder (excludes app/doc bundles).
    var isFolderPinned: Bool {
        isDirectory && !isPackage
    }

    var formattedSize: String {
        if isFolderPinned {
            return "--"
        }
        guard let fileSize else { return "--" }
        return Self.byteFormatter.string(fromByteCount: fileSize)
    }

    var formattedDate: String {
        guard let modifiedDate else { return "--" }
        return Self.dateFormatter.string(from: modifiedDate)
    }

    var formattedPermissions: String {
        guard let mode = posixPermissions else { return "Unavailable" }
        let permBits = mode & 0o777
        let triplets = [(permBits >> 6) & 0o7, (permBits >> 3) & 0o7, permBits & 0o7]
        let symbolic = triplets.map { bits -> String in
            let r = (bits & 0o4) != 0 ? "r" : "-"
            let w = (bits & 0o2) != 0 ? "w" : "-"
            let x = (bits & 0o1) != 0 ? "x" : "-"
            return r + w + x
        }.joined()
        return String(format: "%@ (%03o)", symbolic, permBits)
    }

    private static let byteFormatter: ByteCountFormatter = {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        formatter.allowedUnits = [.useBytes, .useKB, .useMB, .useGB, .useTB]
        return formatter
    }()

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()
}

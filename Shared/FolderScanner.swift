import Foundation
import UniformTypeIdentifiers

/// Top-level folder metadata and entries returned immediately for instant rendering.
struct FolderSummary: Sendable {
    let folderName: String
    let folderURL: URL
    let modifiedDate: Date?
    let items: [FolderItem]
    let fileCount: Int
    let subfolderCount: Int
    let readmeURL: URL?

    var formattedModifiedDate: String {
        guard let modifiedDate else { return "Unknown" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: modifiedDate)
    }
}

/// Result of asynchronous, bounded recursive size calculation.
struct FolderSizeResult: Sendable {
    let totalBytes: Int64
    let scannedItems: Int
    let hitLimit: Bool

    var formattedSize: String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        let base = formatter.string(fromByteCount: totalBytes)
        return hitLimit ? "\(base)+" : base
    }
}

/// Errors surfaced cleanly to the Quick Look UI.
enum FolderScanError: LocalizedError, Sendable {
    case permissionDenied(String)
    case notFound
    case other(String)

    var errorDescription: String? {
        switch self {
        case .permissionDenied(let path):
            return "FolderPeek does not have permission to read \"\(path)\"."
        case .notFound:
            return "The folder could not be found or was moved."
        case .other(let message):
            return message
        }
    }
}

/// Read-only, cancellation-aware scanner for folders previewed in Quick Look.
enum FolderScanner {
    private static let topLevelKeys: [URLResourceKey] = [
        .nameKey,
        .isDirectoryKey,
        .isPackageKey,
        .isHiddenKey,
        .fileSizeKey,
        .totalFileAllocatedSizeKey,
        .contentModificationDateKey,
        .localizedTypeDescriptionKey,
        .contentTypeKey
    ]

    /// Performs a fast, non-recursive scan of top-level folder entries.
    static func scanTopLevel(at url: URL) async -> Result<FolderSummary, FolderScanError> {
        await Task.detached(priority: .userInitiated) {
            let fm = FileManager.default
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: url.path, isDirectory: &isDir) else {
                return .failure(.notFound)
            }

            let folderValues = try? url.resourceValues(forKeys: [.contentModificationDateKey, .localizedNameKey])
            let folderName = folderValues?.localizedName ?? url.lastPathComponent
            let folderModDate = folderValues?.contentModificationDate

            let contents: [URL]
            do {
                contents = try fm.contentsOfDirectory(
                    at: url,
                    includingPropertiesForKeys: topLevelKeys,
                    options: []
                )
            } catch let nsError as NSError {
                if isPermissionError(nsError) {
                    return .failure(.permissionDenied(url.lastPathComponent))
                }
                if nsError.domain == NSCocoaErrorDomain && nsError.code == NSFileReadNoSuchFileError {
                    return .failure(.notFound)
                }
                return .failure(.other(nsError.localizedDescription))
            }

            var items: [FolderItem] = []
            items.reserveCapacity(contents.count)
            var fileCount = 0
            var subfolderCount = 0
            var readmeURL: URL?

            let keySet = Set(topLevelKeys)
            for itemURL in contents {
                if Task.isCancelled { break }

                let values = try? itemURL.resourceValues(forKeys: keySet)
                let name = values?.name ?? itemURL.lastPathComponent
                let isDirectory = values?.isDirectory ?? false
                let isPackage = values?.isPackage ?? false
                let isHidden = (values?.isHidden ?? false) || name.hasPrefix(".")

                let rawSize: Int64?
                if isDirectory && !isPackage {
                    rawSize = nil
                } else if let size = values?.fileSize {
                    rawSize = Int64(size)
                } else if let alloc = values?.totalFileAllocatedSize {
                    rawSize = Int64(alloc)
                } else {
                    rawSize = nil
                }

                let kind = values?.localizedTypeDescription
                    ?? (isDirectory && !isPackage ? "Folder" : (values?.contentType?.localizedDescription ?? "Document"))

                let attrs = try? fm.attributesOfItem(atPath: itemURL.path)
                let posixPerms = (attrs?[.posixPermissions] as? NSNumber)?.intValue

                let item = FolderItem(
                    url: itemURL,
                    name: name,
                    isDirectory: isDirectory,
                    isPackage: isPackage,
                    isHidden: isHidden,
                    fileSize: rawSize,
                    modifiedDate: values?.contentModificationDate,
                    kindDescription: kind,
                    posixPermissions: posixPerms
                )
                items.append(item)

                if item.isFolderPinned {
                    subfolderCount += 1
                } else {
                    fileCount += 1
                }

                if readmeURL == nil && !item.isFolderPinned {
                    let lower = name.lowercased()
                    if lower == "readme.md" || lower == "readme.markdown" {
                        readmeURL = itemURL
                    }
                }
            }

            let summary = FolderSummary(
                folderName: folderName,
                folderURL: url,
                modifiedDate: folderModDate,
                items: items,
                fileCount: fileCount,
                subfolderCount: subfolderCount,
                readmeURL: readmeURL
            )
            return .success(summary)
        }.value
    }

    /// Calculates cumulative folder byte size asynchronously with depth/item caps and cancellation.
    static func calculateTotalSize(at url: URL, maxDepth: Int, maxItems: Int) async -> FolderSizeResult {
        await Task.detached(priority: .utility) {
            let fm = FileManager.default
            let sizeKeys: [URLResourceKey] = [
                .isDirectoryKey,
                .isSymbolicLinkKey,
                .totalFileAllocatedSizeKey,
                .fileSizeKey
            ]
            let keySet = Set(sizeKeys)

            var totalBytes: Int64 = 0
            var scannedItems = 0
            var hitLimit = false

            // Breadth-first traversal so shallow files are always accounted for before hitting caps.
            var queue: [(url: URL, depth: Int)] = [(url, 0)]
            var queueIndex = 0

            while queueIndex < queue.count {
                if Task.isCancelled {
                    return FolderSizeResult(totalBytes: totalBytes, scannedItems: scannedItems, hitLimit: true)
                }

                let current = queue[queueIndex]
                queueIndex += 1

                guard let children = try? fm.contentsOfDirectory(
                    at: current.url,
                    includingPropertiesForKeys: sizeKeys,
                    options: []
                ) else {
                    continue
                }

                for child in children {
                    scannedItems += 1
                    if scannedItems % 64 == 0 && Task.isCancelled {
                        return FolderSizeResult(totalBytes: totalBytes, scannedItems: scannedItems, hitLimit: true)
                    }
                    if scannedItems > maxItems {
                        hitLimit = true
                        return FolderSizeResult(totalBytes: totalBytes, scannedItems: scannedItems - 1, hitLimit: true)
                    }

                    guard let values = try? child.resourceValues(forKeys: keySet) else { continue }
                    if values.isSymbolicLink == true { continue }

                    if values.isDirectory == true {
                        if current.depth + 1 < maxDepth {
                            queue.append((child, current.depth + 1))
                        } else {
                            hitLimit = true
                        }
                    } else {
                        let bytes = values.totalFileAllocatedSize ?? values.fileSize ?? 0
                        totalBytes += Int64(bytes)
                    }
                }
            }

            return FolderSizeResult(totalBytes: totalBytes, scannedItems: scannedItems, hitLimit: hitLimit)
        }.value
    }

    /// Reads a bounded UTF-8 snippet from a README file so huge files cannot stall Quick Look.
    static func loadReadmeSnippet(at url: URL, maxBytes: Int = 16_384) async -> String? {
        await Task.detached(priority: .utility) {
            guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
            defer { try? handle.close() }
            guard let data = try? handle.read(upToCount: maxBytes), !data.isEmpty else { return nil }
            if let text = String(data: data, encoding: .utf8) {
                return text
            }
            return String(decoding: data, as: UTF8.self)
        }.value
    }

    private static func isPermissionError(_ error: NSError) -> Bool {
        if error.domain == NSCocoaErrorDomain && error.code == NSFileReadNoPermissionError {
            return true
        }
        if error.domain == NSPOSIXErrorDomain && (error.code == Int(EACCES) || error.code == Int(EPERM)) {
            return true
        }
        if let underlying = error.userInfo[NSUnderlyingErrorKey] as? NSError {
            return isPermissionError(underlying)
        }
        return false
    }
}

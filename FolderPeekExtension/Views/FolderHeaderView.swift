import AppKit
import SwiftUI

struct FolderHeaderView: View {
    let summary: FolderSummary
    let sizeResult: FolderSizeResult?
    let isCalculatingSize: Bool
    let copiedMessage: String?
    let onCopyPath: () -> Void
    let onRevealInFinder: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 12) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: summary.folderURL.path))
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 44, height: 44)

                VStack(alignment: .leading, spacing: 2) {
                    Text(summary.folderName)
                        .font(.title3.weight(.semibold))
                        .lineLimit(1)

                    Text(summary.folderURL.path)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .help(summary.folderURL.path)

                    Text("Modified \(summary.formattedModifiedDate)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }

                Spacer(minLength: 8)

                HStack(spacing: 6) {
                    Button(action: onCopyPath) {
                        Label(copiedMessage ?? "Copy Path", systemImage: copiedMessage != nil ? "checkmark" : "doc.on.doc")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    Button(action: onRevealInFinder) {
                        Label("Reveal", systemImage: "folder")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }

            HStack(spacing: 8) {
                SummaryPill(
                    icon: "internaldrive",
                    label: sizePillText,
                    isLoading: isCalculatingSize
                )

                SummaryPill(
                    icon: "doc",
                    label: "\(summary.fileCount) \(summary.fileCount == 1 ? "file" : "files")",
                    isLoading: false
                )

                SummaryPill(
                    icon: "folder",
                    label: "\(summary.subfolderCount) \(summary.subfolderCount == 1 ? "subfolder" : "subfolders")",
                    isLoading: false
                )

                Spacer()
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.6))
    }

    private var sizePillText: String {
        if let sizeResult {
            return sizeResult.formattedSize
        }
        return isCalculatingSize ? "Calculating..." : "Size --"
    }
}

private struct SummaryPill: View {
    let icon: String
    let label: String
    let isLoading: Bool

    var body: some View {
        HStack(spacing: 5) {
            if isLoading {
                ProgressView()
                    .controlSize(.mini)
            } else {
                Image(systemName: icon)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundStyle(.primary)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(Color(nsColor: .quaternaryLabelColor).opacity(0.22))
        )
    }
}

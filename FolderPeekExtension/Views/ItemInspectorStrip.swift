import AppKit
import SwiftUI

struct ItemInspectorStrip: View {
    let item: FolderItem
    let onCopyPath: () -> Void
    let onRevealInFinder: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            FileThumbnailView(
                url: item.url,
                size: 28,
                cornerRadius: 5,
                isDimmed: item.isHidden
            )

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(item.name)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)

                    Text("•")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)

                    Text(item.isFolderPinned ? item.kindDescription : "\(item.kindDescription), \(item.formattedSize)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    Text("•")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)

                    Text(item.formattedPermissions)
                        .font(.caption2.monospaced())
                        .foregroundStyle(.secondary)
                }

                Text(item.url.path)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .help(item.url.path)
            }

            Spacer(minLength: 8)

            HStack(spacing: 6) {
                Button("Copy Path", action: onCopyPath)
                    .buttonStyle(.bordered)
                    .controlSize(.mini)

                Button("Reveal", action: onRevealInFinder)
                    .buttonStyle(.bordered)
                    .controlSize(.mini)

                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.caption2)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("Close inspector")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color(nsColor: .controlBackgroundColor))
    }
}

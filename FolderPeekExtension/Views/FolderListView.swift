import AppKit
import SwiftUI

struct FolderListView: View {
    let items: [FolderItem]
    @Binding var selectedItemID: URL?

    var body: some View {
        VStack(spacing: 0) {
            // Column headers
            HStack(spacing: 8) {
                Text("Name")
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("Kind")
                    .frame(width: 120, alignment: .leading)
                Text("Date Modified")
                    .frame(width: 135, alignment: .leading)
                Text("Size")
                    .frame(width: 72, alignment: .trailing)
            }
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
            .background(Color(nsColor: .windowBackgroundColor).opacity(0.8))

            Divider()

            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        FolderListRow(
                            item: item,
                            isSelected: selectedItemID == item.id,
                            isAlternate: index.isMultiple(of: 2)
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if selectedItemID == item.id {
                                selectedItemID = nil
                            } else {
                                selectedItemID = item.id
                            }
                        }
                    }
                }
            }
        }
    }
}

private struct FolderListRow: View {
    let item: FolderItem
    let isSelected: Bool
    let isAlternate: Bool

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 8) {
                FileThumbnailView(
                    url: item.url,
                    size: 22,
                    cornerRadius: 4,
                    isDimmed: item.isHidden
                )

                Text(item.name)
                    .font(.callout)
                    .foregroundStyle(item.isHidden ? .secondary : .primary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(item.kindDescription)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .frame(width: 120, alignment: .leading)

            Text(item.formattedDate)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .frame(width: 135, alignment: .leading)

            Text(item.formattedSize)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .frame(width: 72, alignment: .trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 5)
        .background(rowBackground)
    }

    private var rowBackground: Color {
        if isSelected {
            return Color.accentColor.opacity(0.22)
        }
        if !isAlternate {
            return Color(nsColor: .alternatingContentBackgroundColors.last ?? .controlBackgroundColor).opacity(0.35)
        }
        return Color.clear
    }
}

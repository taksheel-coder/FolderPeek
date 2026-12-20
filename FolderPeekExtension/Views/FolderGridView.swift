import AppKit
import SwiftUI

struct FolderGridView: View {
    let items: [FolderItem]
    @Binding var selectedItemID: URL?

    private let columns = [
        GridItem(.adaptive(minimum: 96, maximum: 120), spacing: 12, alignment: .top)
    ]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(items) { item in
                    FolderGridTile(
                        item: item,
                        isSelected: selectedItemID == item.id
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
            .padding(16)
        }
    }
}

private struct FolderGridTile: View {
    let item: FolderItem
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 6) {
            FileThumbnailView(
                url: item.url,
                size: 54,
                cornerRadius: 6,
                isDimmed: item.isHidden
            )

            Text(item.name)
                .font(.caption)
                .foregroundStyle(item.isHidden ? .secondary : .primary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .truncationMode(.middle)
                .frame(height: 30, alignment: .top)

            if !item.isFolderPinned {
                Text(item.formattedSize)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isSelected ? Color.accentColor.opacity(0.2) : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(isSelected ? Color.accentColor.opacity(0.6) : Color.clear, lineWidth: 1)
        )
    }
}

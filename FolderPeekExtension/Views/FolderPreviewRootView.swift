import SwiftUI

struct FolderPreviewRootView: View {
    @ObservedObject var viewModel: FolderPreviewViewModel

    var body: some View {
        VStack(spacing: 0) {
            if let error = viewModel.error {
                errorStateView(error)
            } else if viewModel.isLoading && viewModel.summary == nil {
                loadingStateView
            } else if let summary = viewModel.summary {
                FolderHeaderView(
                    summary: summary,
                    sizeResult: viewModel.sizeResult,
                    isCalculatingSize: viewModel.isCalculatingSize,
                    copiedMessage: viewModel.copiedMessage,
                    onCopyPath: { viewModel.copyPath(summary.folderURL) },
                    onRevealInFinder: { viewModel.revealInFinder(summary.folderURL) }
                )

                Divider()

                toolbarView

                Divider()

                contentArea(summary: summary)

                if let readme = viewModel.readmeContent,
                   let readmeURL = summary.readmeURL {
                    Divider()
                    ReadmePreviewSection(
                        filename: readmeURL.lastPathComponent,
                        content: readme,
                        isExpanded: $viewModel.isReadmeExpanded
                    )
                }

                if let selected = viewModel.selectedItem {
                    Divider()
                    ItemInspectorStrip(
                        item: selected,
                        onCopyPath: { viewModel.copyPath(selected.url) },
                        onRevealInFinder: { viewModel.revealInFinder(selected.url) },
                        onDismiss: { viewModel.selectedItemID = nil }
                    )
                }
            } else {
                loadingStateView
            }
        }
        .frame(minWidth: 600, minHeight: 420)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var toolbarView: some View {
        HStack(spacing: 10) {
            Picker("View", selection: $viewModel.viewMode) {
                ForEach(ViewMode.allCases) { mode in
                    Image(systemName: mode.systemImage)
                        .tag(mode)
                        .help("\(mode.title) View")
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 72)

            HStack(spacing: 4) {
                Menu {
                    ForEach(SortOption.allCases) { option in
                        Button {
                            if viewModel.sortOption == option {
                                viewModel.sortAscending.toggle()
                            } else {
                                viewModel.sortOption = option
                                viewModel.sortAscending = true
                            }
                        } label: {
                            HStack {
                                Text(option.title)
                                if viewModel.sortOption == option {
                                    Image(systemName: viewModel.sortAscending ? "chevron.up" : "chevron.down")
                                }
                            }
                        }
                    }
                } label: {
                    Label("Sort: \(viewModel.sortOption.title)", systemImage: "arrow.up.arrow.down")
                        .font(.caption)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                Button {
                    viewModel.sortAscending.toggle()
                } label: {
                    Image(systemName: viewModel.sortAscending ? "arrow.up" : "arrow.down")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
                .help(viewModel.sortAscending ? "Ascending" : "Descending")
            }

            Toggle(isOn: $viewModel.showHiddenFiles) {
                Label("Hidden", systemImage: viewModel.showHiddenFiles ? "eye" : "eye.slash")
                    .font(.caption)
            }
            .toggleStyle(.button)
            .controlSize(.small)
            .help("Show or hide dotfiles (.git, .env, etc.)")

            Spacer(minLength: 8)

            HStack(spacing: 5) {
                Image(systemName: "magnifyingglass")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                TextField("Filter items...", text: $viewModel.searchText)
                    .textFieldStyle(.plain)
                    .font(.caption)
                    .frame(width: 150)

                if !viewModel.searchText.isEmpty {
                    Button {
                        viewModel.searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color(nsColor: .textBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(Color(nsColor: .separatorColor), lineWidth: 0.5)
            )
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    @ViewBuilder
    private func contentArea(summary: FolderSummary) -> some View {
        let items = viewModel.filteredAndSortedItems
        if items.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: summary.items.isEmpty ? "folder" : "line.3.horizontal.decrease.circle")
                    .font(.system(size: 32))
                    .foregroundStyle(.tertiary)

                Text(summary.items.isEmpty ? "This folder is empty" : "No matching items")
                    .font(.headline)
                    .foregroundStyle(.secondary)

                if !summary.items.isEmpty && !viewModel.showHiddenFiles && viewModel.searchText.isEmpty {
                    Text("Contains hidden dotfiles. Enable \"Hidden\" above to view them.")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            switch viewModel.viewMode {
            case .list:
                FolderListView(items: items, selectedItemID: $viewModel.selectedItemID)
            case .grid:
                FolderGridView(items: items, selectedItemID: $viewModel.selectedItemID)
            }
        }
    }

    private var loadingStateView: some View {
        VStack(spacing: 10) {
            ProgressView()
                .controlSize(.regular)
            Text("Scanning folder...")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func errorStateView(_ error: FolderScanError) -> some View {
        VStack(spacing: 12) {
            Image(systemName: isPermissionError(error) ? "lock.shield" : "exclamationmark.triangle")
                .font(.system(size: 38))
                .foregroundStyle(.secondary)

            Text(isPermissionError(error) ? "Access Restricted" : "Unable to Preview Folder")
                .font(.headline)

            Text(error.localizedDescription)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 380)

            if let url = viewModel.folderURL {
                HStack(spacing: 8) {
                    Button("Copy Path") {
                        viewModel.copyPath(url)
                    }
                    .buttonStyle(.bordered)

                    Button("Reveal in Finder") {
                        viewModel.revealInFinder(url)
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.top, 4)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func isPermissionError(_ error: FolderScanError) -> Bool {
        if case .permissionDenied = error { return true }
        return false
    }
}

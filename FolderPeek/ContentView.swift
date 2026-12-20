import SwiftUI

struct ContentView: View {
    @StateObject private var settings = FolderPeekSettings()
    @StateObject private var statusService = ExtensionStatusService()

    private let itemCapOptions = [1_000, 2_500, 5_000, 10_000, 25_000]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                headerSection

                extensionStatusCard

                preferencesCard

                cacheResetCard

                footerSection
            }
            .padding(22)
        }
        .frame(minWidth: 520, idealWidth: 540, minHeight: 600, idealHeight: 620)
        .onAppear {
            statusService.checkStatus()
        }
    }

    private var headerSection: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.accentColor.opacity(0.14))
                    .frame(width: 56, height: 56)

                Image(systemName: "folder.badge.gearshape")
                    .font(.system(size: 26, weight: .medium))
                    .foregroundStyle(Color.accentColor)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text("FolderPeek")
                        .font(.title2.weight(.bold))

                    Text("Sandboxed • Offline Only")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(Color(nsColor: .quaternaryLabelColor).opacity(0.2))
                        )
                }

                Text("Press Spacebar on any folder in Finder to preview its contents natively.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
    }

    private var extensionStatusCard: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 10) {
                    statusBadgeIcon

                    VStack(alignment: .leading, spacing: 2) {
                        Text(statusService.status.title)
                            .font(.headline)
                        Text(statusService.status.detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Button {
                        statusService.checkStatus()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .buttonStyle(.bordered)
                    .help("Refresh extension status")
                }

                Divider()

                HStack {
                    Button {
                        statusService.openSystemSettings()
                    } label: {
                        Label("Open System Settings", systemImage: "gearshape")
                    }
                    .buttonStyle(.borderedProminent)

                    Text("General → Login Items & Extensions → Quick Look")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)

                    Spacer()
                }
            }
            .padding(6)
        } label: {
            Label("Quick Look Extension", systemImage: "puzzlepiece.extension")
                .font(.subheadline.weight(.semibold))
        }
    }

    @ViewBuilder
    private var statusBadgeIcon: some View {
        switch statusService.status {
        case .checking:
            ProgressView()
                .controlSize(.small)
                .frame(width: 24, height: 24)
        case .enabled:
            Image(systemName: "checkmark.circle.fill")
                .font(.title2)
                .foregroundStyle(.green)
        case .disabled:
            Image(systemName: "pause.circle.fill")
                .font(.title2)
                .foregroundStyle(.orange)
        case .notRegistered:
            Image(systemName: "exclamationmark.circle.fill")
                .font(.title2)
                .foregroundStyle(.yellow)
        case .unknownNeedsSettingsCheck:
            Image(systemName: "info.circle.fill")
                .font(.title2)
                .foregroundStyle(.blue)
        }
    }

    private var preferencesCard: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Default View Mode")
                            .font(.callout.weight(.medium))
                        Text("Initial layout when pressing Spacebar on a folder.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Picker("Default View Mode", selection: $settings.defaultViewMode) {
                        ForEach(ViewMode.allCases) { mode in
                            Label(mode.title, systemImage: mode.systemImage)
                                .tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 150)
                }

                Divider()

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Max Recursive Scan Depth: \(settings.maxScanDepth)")
                            .font(.callout.weight(.medium))
                        Text("Bounds background folder size calculation to keep previews fast.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Stepper("", value: $settings.maxScanDepth, in: 1...10)
                        .labelsHidden()
                }

                Divider()

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Max Item Cap for Size Scan")
                            .font(.callout.weight(.medium))
                        Text("Stops counting after this many entries (e.g. node_modules, DerivedData).")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Picker("Max Item Cap", selection: $settings.maxItemCount) {
                        ForEach(itemCapOptions, id: \.self) { count in
                            Text(count.formatted())
                                .tag(count)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 110)
                }

                Divider()

                Toggle(isOn: $settings.showHiddenFilesByDefault) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Show Hidden Dotfiles by Default")
                            .font(.callout.weight(.medium))
                        Text("Display .git, .env, and other hidden entries without toggling.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .toggleStyle(.switch)
            }
            .padding(6)
        } label: {
            Label("Preview Preferences", systemImage: "slider.horizontal.3")
                .font(.subheadline.weight(.semibold))
        }
    }

    private var cacheResetCard: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Reset Quick Look Cache")
                            .font(.callout.weight(.medium))
                        Text("Runs qlmanage -r and qlmanage -r cache so extension changes apply immediately.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Button {
                        statusService.resetQuickLookCache()
                    } label: {
                        if statusService.isResettingCache {
                            ProgressView()
                                .controlSize(.small)
                        } else {
                            Label("Reset Cache", systemImage: "trash.circle")
                        }
                    }
                    .buttonStyle(.bordered)
                    .disabled(statusService.isResettingCache)
                }

                if let message = statusService.cacheResetMessage {
                    HStack(spacing: 8) {
                        Text(message)
                            .font(.caption)
                            .foregroundStyle(statusService.cacheResetDidFailInSandbox ? .orange : .green)

                        Spacer()

                        if statusService.cacheResetDidFailInSandbox {
                            Button("Copy Command") {
                                statusService.copyResetCommand()
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                    }
                }
            }
            .padding(6)
        } label: {
            Label("Troubleshooting", systemImage: "wrench.and.screwdriver")
                .font(.subheadline.weight(.semibold))
        }
    }

    private var footerSection: some View {
        HStack {
            Text("Hidden from Dock & Cmd+Tab. Quick Look works even if quit.")
                .font(.caption2)
                .foregroundStyle(.tertiary)

            Spacer()

            Button("Quit FolderPeek") {
                NSApp.terminate(nil)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .keyboardShortcut("q", modifiers: .command)
        }
    }
}

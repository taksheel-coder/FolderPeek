import AppKit
import Foundation
import Combine

enum ExtensionStatus: Equatable {
    case checking
    case enabled
    case disabled
    case notRegistered
    case unknownNeedsSettingsCheck(String)

    var title: String {
        switch self {
        case .checking:
            return "Checking extension status..."
        case .enabled:
            return "Active in Quick Look"
        case .disabled:
            return "Disabled in System Settings"
        case .notRegistered:
            return "Not Yet Registered"
        case .unknownNeedsSettingsCheck:
            return "Check in System Settings"
        }
    }

    var detail: String {
        switch self {
        case .checking:
            return "Querying macOS PlugInKit registry..."
        case .enabled:
            return "Select any folder in Finder and press Spacebar to preview its contents."
        case .disabled:
            return "Enable FolderPeek Quick Look under System Settings → General → Login Items & Extensions → Quick Look."
        case .notRegistered:
            return "Move FolderPeek.app to /Applications or launch it once, then enable it in System Settings."
        case .unknownNeedsSettingsCheck(let note):
            return note
        }
    }
}

@MainActor
final class ExtensionStatusService: ObservableObject {
    static let extensionBundleID = "com.folderpeek.app.extension"
    static let settingsURLString = "x-apple.systempreferences:com.apple.LoginItems-Settings.extension"
    static let resetTerminalCommand = "qlmanage -r && qlmanage -r cache"

    @Published var status: ExtensionStatus = .checking
    @Published var isResettingCache = false
    @Published var cacheResetMessage: String?
    @Published var cacheResetDidFailInSandbox = false

    func checkStatus() {
        status = .checking
        Task {
            let result = await Self.runCommand(
                executablePath: "/usr/bin/pluginkit",
                arguments: ["-m", "-D", "-p", "com.apple.quicklook.preview", "-i", Self.extensionBundleID]
            )

            switch result {
            case .success(let output):
                let lines = output
                    .split(whereSeparator: \.isNewline)
                    .map { String($0).trimmingCharacters(in: .whitespaces) }
                    .filter { $0.contains(Self.extensionBundleID) }

                if let match = lines.first {
                    if match.hasPrefix("+") {
                        self.status = .enabled
                    } else if match.hasPrefix("-") {
                        self.status = .disabled
                    } else {
                        self.status = .unknownNeedsSettingsCheck("Extension found. Verify it is toggled on under Login Items & Extensions → Quick Look.")
                    }
                } else {
                    self.status = .notRegistered
                }

            case .failure:
                self.status = .unknownNeedsSettingsCheck("App Sandbox prevents querying PlugInKit directly. Open System Settings to verify FolderPeek is enabled under Quick Look.")
            }
        }
    }

    func openSystemSettings() {
        if let url = URL(string: Self.settingsURLString) {
            NSWorkspace.shared.open(url)
        }
    }

    func resetQuickLookCache() {
        isResettingCache = true
        cacheResetMessage = nil
        cacheResetDidFailInSandbox = false

        Task {
            let r1 = await Self.runCommand(executablePath: "/usr/bin/qlmanage", arguments: ["-r"])
            let r2 = await Self.runCommand(executablePath: "/usr/bin/qlmanage", arguments: ["-r", "cache"])

            self.isResettingCache = false

            if case .success = r1, case .success = r2 {
                self.cacheResetMessage = "Quick Look cache and daemon reset successfully."
                self.cacheResetDidFailInSandbox = false
            } else {
                self.cacheResetMessage = "App Sandbox blocked running qlmanage directly. Copy and run the command below in Terminal if previews don't refresh."
                self.cacheResetDidFailInSandbox = true
            }
        }
    }

    func copyResetCommand() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(Self.resetTerminalCommand, forType: .string)
        cacheResetMessage = "Copied: \(Self.resetTerminalCommand)"
    }

    private static func runCommand(executablePath: String, arguments: [String]) async -> Result<String, Error> {
        await Task.detached(priority: .userInitiated) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: executablePath)
            process.arguments = arguments

            let stdout = Pipe()
            let stderr = Pipe()
            process.standardOutput = stdout
            process.standardError = stderr

            do {
                try process.run()
                process.waitUntilExit()

                let outData = stdout.fileHandleForReading.readDataToEndOfFile()
                let errData = stderr.fileHandleForReading.readDataToEndOfFile()
                let combined = (String(data: outData, encoding: .utf8) ?? "") + "\n" + (String(data: errData, encoding: .utf8) ?? "")

                if process.terminationStatus == 0 {
                    return .success(combined)
                }
                return .failure(NSError(
                    domain: "FolderPeekProcess",
                    code: Int(process.terminationStatus),
                    userInfo: [NSLocalizedDescriptionKey: combined]
                ))
            } catch {
                return .failure(error)
            }
        }.value
    }
}

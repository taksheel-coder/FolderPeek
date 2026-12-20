import Cocoa
import Quartz
import SwiftUI

final class PreviewViewController: NSViewController, QLPreviewingController {
    private let viewModel = FolderPreviewViewModel()
    private var hostingView: NSHostingView<FolderPreviewRootView>?

    override func loadView() {
        let rootView = NSView(frame: NSRect(x: 0, y: 0, width: 700, height: 480))
        rootView.wantsLayer = true
        self.view = rootView
        self.preferredContentSize = NSSize(width: 700, height: 480)

        let hosting = NSHostingView(rootView: FolderPreviewRootView(viewModel: viewModel))
        hosting.translatesAutoresizingMaskIntoConstraints = false
        rootView.addSubview(hosting)

        NSLayoutConstraint.activate([
            hosting.leadingAnchor.constraint(equalTo: rootView.leadingAnchor),
            hosting.trailingAnchor.constraint(equalTo: rootView.trailingAnchor),
            hosting.topAnchor.constraint(equalTo: rootView.topAnchor),
            hosting.bottomAnchor.constraint(equalTo: rootView.bottomAnchor)
        ])

        self.hostingView = hosting
    }

    func preparePreviewOfFile(at url: URL, completionHandler handler: @escaping (Error?) -> Void) {
        Task { @MainActor [weak self] in
            guard let self else {
                handler(nil)
                return
            }
            await self.viewModel.load(url: url)
            handler(nil)
        }
    }

    override func viewWillDisappear() {
        super.viewWillDisappear()
        Task { @MainActor [weak self] in
            self?.viewModel.cancelAll()
        }
    }

    deinit {
        let vm = viewModel
        Task { @MainActor in
            vm.cancelAll()
        }
    }
}

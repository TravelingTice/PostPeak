import AppKit
import SwiftUI

@main
enum PostPeakApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var controller: StatusBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let store = PulseStore()
        if let path = ProcessInfo.processInfo.environment["POSTPEAK_SNAPSHOT"] {
            snapshot(store: store, to: path)
            NSApp.terminate(nil)
            return
        }
        controller = StatusBarController(store: store)
    }

    // Renders the popover to a PNG, handy for screenshots in the README
    @MainActor private func snapshot(store: PulseStore, to path: String) {
        let renderer = ImageRenderer(content: PopoverView(store: store).environment(\.colorScheme, .dark).background(Color(white: 0.16)))
        renderer.scale = 2
        guard let image = renderer.nsImage, let tiff = image.tiffRepresentation,
              let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) else { return }
        try? png.write(to: URL(fileURLWithPath: path))
    }
}

final class StatusBarController {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let popover = NSPopover()
    private let store: PulseStore

    init(store: PulseStore) {
        self.store = store
        let host = NSHostingController(rootView: PopoverView(store: store))
        host.sizingOptions = .preferredContentSize
        popover.contentViewController = host
        popover.behavior = .transient
        popover.animates = true

        item.button?.target = self
        item.button?.action = #selector(toggle)
        item.button?.imagePosition = .imageLeft
        store.onUpdate = { [weak self] in self?.render() }
        render()
    }

    private func render() {
        let mode = store.menuBarMode
        let score = EngagementModel.score(mode, at: store.now)
        let tier = HeatTier(score: score)
        guard let button = item.button else { return }
        button.image = Self.dot(tier.nsColor)
        let suffix = mode == .all ? "" : " " + (mode == .x ? "𝕏" : "R")
        button.attributedTitle = NSAttributedString(
            string: " \(score)%\(suffix)",
            attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .medium)]
        )
        button.toolTip = "PostPeak · \(tier.label) (\(mode.name))"
    }

    static func dot(_ color: NSColor) -> NSImage {
        let image = NSImage(size: NSSize(width: 12, height: 12), flipped: false) { rect in
            color.withAlphaComponent(0.3).setFill()
            NSBezierPath(ovalIn: rect).fill()
            color.setFill()
            NSBezierPath(ovalIn: rect.insetBy(dx: 2, dy: 2)).fill()
            return true
        }
        image.isTemplate = false
        return image
    }

    @objc private func toggle() {
        if popover.isShown {
            popover.performClose(nil)
            return
        }
        store.previewDay = nil
        store.refresh()
        guard let button = item.button else { return }
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        NSApp.activate(ignoringOtherApps: true)
        popover.contentViewController?.view.window?.makeKey()
    }
}

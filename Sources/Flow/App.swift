import AppKit
import SwiftUI

@main struct FlowApp: App {
    @NSApplicationDelegateAdaptor(Delegate.self) var delegate
    var body: some Scene { Settings { EmptyView() } }
}

@MainActor final class Delegate: NSObject, NSApplicationDelegate {
    let store = Store()
    private var item: NSStatusItem!
    private let popup = NSPopover()
    private var panel: NSPanel!
    private let hudSize = NSSize(width: 316, height: 68)
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "checklist", accessibilityDescription: "Flow tasks")
        item.button?.target = self; item.button?.action = #selector(toggleMenu)
        popup.behavior = .transient
        popup.contentViewController = NSHostingController(rootView: TaskMenu(store: store, started: { [weak self] in self?.popup.performClose(nil) }))
        panel = NSPanel(contentRect: NSRect(x: 0,y: 0,width: hudSize.width,height: hudSize.height), styleMask: [.borderless,.nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false
        panel.level = .floating; panel.hidesOnDeactivate = false; panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle]
        let host = NSHostingView(rootView: TimerHUD(store: store).frame(width: hudSize.width, height: hudSize.height))
        host.sizingOptions = []
        panel.contentView = host
        panel.setContentSize(hudSize)
        store.changed = { [weak self] in self?.refresh() }
        NotificationCenter.default.addObserver(self, selector: #selector(screenChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(woke), name: NSWorkspace.didWakeNotification, object: nil)
        refresh()
    }
    @objc private func toggleMenu() {
        if popup.isShown { popup.performClose(nil) } else if let button = item.button { popup.show(relativeTo: button.bounds, of: button, preferredEdge: .minY) }
    }
    @objc private func woke() { store.reconcile() }
    @objc private func screenChanged() { refresh() }
    private func refresh() {
        let appearance = store.state.preferences.appearance
        NSApp.appearance = appearance == "System" ? nil : NSAppearance(named: appearance == "Dark" ? .darkAqua : .aqua)
        guard store.state.session != nil else { panel.orderOut(nil); return }
        guard let screen = NSScreen.screens.first else { return }
        let f = screen.frame, size = hudSize
        let x = store.state.preferences.right ? screen.visibleFrame.maxX - size.width - 8 : f.midX - size.width / 2
        let target = NSRect(x: x.rounded(), y: screen.visibleFrame.maxY - size.height, width: size.width, height: size.height)
        panel.setFrame(target, display: true)
        if !panel.isVisible { panel.orderFrontRegardless(); panel.setFrame(target, display: true) }
    }
}

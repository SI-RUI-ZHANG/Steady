import AppKit
import ServiceManagement
import SteadyMenu
import SwiftUI

@main
@MainActor
struct Steady {
    static func main() {
        let app = NSApplication.shared
        let delegate = App()
        app.setActivationPolicy(.accessory)
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor
final class App: NSObject, NSApplicationDelegate, NSPopoverDelegate, ObservableObject {
    let text = MenuText.resolve()
    let latency = Latency()
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let panel = NSPopover()
    private var control: Control?
    private var terminating = false
    @Published private(set) var enabled = false
    @Published private(set) var busy = false
    @Published private(set) var login = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        let button = item.button
        button?.target = self
        button?.action = #selector(togglePanel)
        updateIcon()
        panel.behavior = .transient
        panel.delegate = self
        if SMAppService.mainApp.status != .enabled {
            DispatchQueue.main.async { self.openPanel() }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        openPanel()
        return false
    }

    private func updateIcon() {
        let icon = NSImage(systemSymbolName: "waveform.path.ecg", accessibilityDescription: "Steady")
        icon?.isTemplate = true
        item.button?.image = icon
        item.button?.appearsDisabled = !enabled
        item.button?.toolTip = enabled ? "Steady · \(text.mode)" : "Steady"
    }

    @objc private func togglePanel() {
        if panel.isShown { panel.performClose(nil) } else { openPanel() }
    }

    private func openPanel(attempts: Int = 20) {
        guard !terminating, !panel.isShown, let button = item.button else { return }
        guard let window = button.window, window.screen != nil, !button.bounds.isEmpty else {
            if attempts > 0 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { self.openPanel(attempts: attempts - 1) }
            }
            return
        }
        login = SMAppService.mainApp.status == .enabled
        let host = NSHostingController(rootView: Panel(model: self))
        let size = host.sizeThatFits(in: NSSize(width: 236, height: 500))
        host.sizingOptions = []
        host.view.setFrameSize(size)
        host.preferredContentSize = size
        panel.contentSize = size
        panel.animates = false
        panel.contentViewController = host
        panel.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        host.view.window?.makeKey()
    }

    func popoverDidClose(_ notification: Notification) {
        latency.stop()
        panel.contentViewController = nil
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        latency.stop()
        guard let control else { return .terminateNow }
        terminating = true
        control.stop()
        return .terminateLater
    }

    func setLogin(_ value: Bool) {
        let service = SMAppService.mainApp
        defer { login = service.status == .enabled }
        do {
            if value {
                if service.status != .requiresApproval { try service.register() }
                if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            } else {
                try service.unregister()
            }
        } catch { alert(text.login, error.localizedDescription) }
    }

    func setMode(_ value: Bool) {
        guard enabled != value, !busy, !terminating else { return }
        if let control { control.set(value); return }
        guard value, AWDL.up == true else { alert(text.mode, text.unavailable); return }
        let session = Control(update: { [weak self] active, waiting in
            self?.enabled = active
            self?.busy = waiting
            self?.updateIcon()
        }, ended: { [weak self] ok in
            guard let self else { return }
            self.control = nil
            self.enabled = false
            self.busy = false
            self.updateIcon()
            if self.terminating { NSApp.reply(toApplicationShouldTerminate: true) }
            else if !ok { self.alert(self.text.mode, self.text.failed) }
        })
        do {
            try session.start(prompt: text.permission)
            control = session
        } catch { alert(text.mode, text.failed) }
    }

    private func alert(_ title: String, _ message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.runModal()
    }
}

private struct Panel: View {
    @ObservedObject var model: App

    var body: some View {
        SteadyMenu(enabled: Binding(get: { model.enabled }, set: { model.setMode($0) }),
                   launchAtLogin: Binding(get: { model.login }, set: { model.setLogin($0) }),
                   text: model.text, busy: model.busy, onQuit: { NSApp.terminate(nil) }) {
            Trace(latency: model.latency, unavailable: model.text.noPing)
        }
    }
}

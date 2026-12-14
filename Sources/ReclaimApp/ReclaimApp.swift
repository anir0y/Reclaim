import SwiftUI
import Carbon
import ReclaimCore

@main
struct ReclaimApp: App {
    @State private var state = AppState()
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @AppStorage("appearanceMode") private var appearanceRaw = AppearanceMode.system.rawValue

    private var appearance: AppearanceMode {
        AppearanceMode(rawValue: appearanceRaw) ?? .system
    }

    var body: some Scene {
        Window("Reclaim", id: "main") {
            MainView()
                .environment(state)
                .frame(minWidth: 920, minHeight: 620)
                .preferredColorScheme(appearance.colorScheme)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1120, height: 780)
        .commands {
            if Updater.isConfigured {
                CommandGroup(after: .appInfo) {
                    Button("Check for Updates…") {
                        HotKey.action?()
                        UpdateController.shared.check()
                    }
                }
            }
            CommandGroup(replacing: .newItem) {
                Button("Review Files with AI…") { AppDelegate.chooseAndOpen(apps: false) }
                    .keyboardShortcut("o", modifiers: .command)
                Button("Uninstall an App…") { AppDelegate.chooseAndOpen(apps: true) }
                    .keyboardShortcut("u", modifiers: [.command, .shift])
            }
            CommandGroup(replacing: .appSettings) {
                Button("Settings…") {
                    state.showSettings = true
                    HotKey.action?()
                }.keyboardShortcut(",", modifiers: .command)
            }
        }

        MenuBarExtra {
            MenuPanel()
                .environment(state)
                .preferredColorScheme(appearance.colorScheme)
        } label: {
            MenuLabel().environment(state)
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    @MainActor static var state: AppState? {
        didSet { if let state, !pending.isEmpty { state.open(pending); pending = [] } }
    }
    @MainActor private static var pending: [URL] = []

    @MainActor static func open(_ urls: [URL]) {
        HotKey.action?()
        if let state { state.open(urls) } else { pending += urls }
    }

    @MainActor static func chooseAndOpen(apps: Bool) {
        HotKey.action?()
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = !apps
        panel.canChooseDirectories = !apps
        panel.prompt = apps ? "Uninstall" : "Review"
        if apps {
            panel.allowedContentTypes = [.applicationBundle]
            panel.directoryURL = URL(fileURLWithPath: "/Applications")
        }
        if panel.runModal() == .OK { open(panel.urls) }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        Task { @MainActor in AppDelegate.open(urls) }
    }

    @objc func reviewFiles(_ pboard: NSPasteboard, userData: String?, error: AutoreleasingUnsafeMutablePointer<NSString>?) {
        let urls = (pboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL]) ?? []
        Task { @MainActor in AppDelegate.open(urls) }
    }

    @objc func uninstallApp(_ pboard: NSPasteboard, userData: String?, error: AutoreleasingUnsafeMutablePointer<NSString>?) {
        let urls = (pboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL]) ?? []
        Task { @MainActor in
            if let app = urls.first(where: { $0.pathExtension == "app" }) { AppDelegate.open([app]) }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.servicesProvider = self
        NSUpdateDynamicServices()
        HotKey.register()
        if Updater.isConfigured {
            Task { @MainActor in UpdateController.shared.checkInBackground() }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            if !NSApp.windows.contains(where: { $0.isVisible && $0.styleMask.contains(.titled) }) { HotKey.action?() }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { HotKey.action?() }
        return true
    }
}

struct MenuLabel: View {
    @Environment(AppState.self) var state
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        HStack(spacing: 4) {
            ReclaimMark().fill(.primary).frame(width: 14, height: 14)
            Text(FS.format(state.disk.free))
        }
        .onAppear {
            AppDelegate.state = state
            HotKey.action = {
                NSApp.activate(ignoringOtherApps: true)
                openWindow(id: "main")
            }
        }
    }
}

/// Global ⌥⌘R hotkey to summon Reclaim from anywhere.
enum HotKey {
    static var action: (() -> Void)?
    private static var ref: EventHotKeyRef?

    static func register() {
        guard ref == nil else { return }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            DispatchQueue.main.async { HotKey.action?() }
            return noErr
        }, 1, &spec, nil, nil)
        // kVK_ANSI_R = 15
        RegisterEventHotKey(15, UInt32(cmdKey | optionKey), EventHotKeyID(signature: 0x52434C4D, id: 1), GetApplicationEventTarget(), 0, &ref)
    }
}

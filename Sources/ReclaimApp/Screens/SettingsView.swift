import SwiftUI
import ReclaimCore

struct SettingsView: View {
    @Environment(AppState.self) var state
    @State private var fda = Permissions.hasFullDiskAccess
    @AppStorage("suggestProjectCleanup") private var suggestProjects = true

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                AppearanceSettings()

                if Updater.isConfigured {
                    UpdateSettings()
                }

                SmartSettings()

                Toggle("Suggest cleanup for old project folders", isOn: $suggestProjects)
                    .toggleStyle(.switch)
                    .font(uiFont(13, .medium))
                    .card()

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Full Disk Access").font(uiFont(13.5, .semibold))
                        Tag(text: fda ? "Granted" : "Not granted", color: fda ? Theme.safe : Theme.review)
                        Spacer()
                        Button("Open Privacy Settings", systemImage: "lock") {
                            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles")!)
                        }
                        Button("Check again") { fda = Permissions.hasFullDiskAccess }
                    }
                }
                .card()

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Never Touch").font(uiFont(13.5, .semibold))
                        Spacer()
                        Button("Add…", systemImage: "plus") {
                            let panel = NSOpenPanel()
                            panel.canChooseDirectories = true
                            panel.canChooseFiles = true
                            panel.allowsMultipleSelection = true
                            if panel.runModal() == .OK {
                                panel.urls.forEach { state.neverTouch($0.standardizedFileURL.path) }
                            }
                        }
                    }
                    if state.neverTouch.isEmpty {
                        Text("Protected folders you add here will never be scanned or removed.")
                            .font(uiFont(12))
                            .foregroundStyle(Theme.text2)
                    }
                    ForEach(state.neverTouch, id: \.self) { p in
                        HStack {
                            Text(shortPath(p)).font(mono(11.5)).lineLimit(1).truncationMode(.middle)
                            Spacer()
                            Button("Remove") { state.allowAgain(p) }
                                .buttonStyle(.reclaim(.plain, size: .small))
                                .foregroundStyle(Theme.text2)
                        }
                        .padding(.vertical, 3)
                    }
                }
                .card()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Command line").font(uiFont(13.5, .semibold))
                    Text("ln -s /Applications/Reclaim.app/Contents/Resources/reclaim /usr/local/bin/reclaim")
                        .font(mono(11))
                        .foregroundStyle(Theme.text2)
                        .textSelection(.enabled)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.cardHi, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .card()

                AuthorSummaryCard()
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 24)
            .frame(maxWidth: 980)
            .frame(maxWidth: .infinity)
        }
    }
}

struct AppearanceSettings: View {
    @AppStorage("appearanceMode") private var appearanceRaw = AppearanceMode.system.rawValue

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Appearance").font(uiFont(13.5, .semibold))
                Text("Follow macOS or pick Light or Dark mode.")
                    .font(uiFont(12))
                    .foregroundStyle(Theme.text2)
            }
            Spacer()
            Picker("", selection: $appearanceRaw) {
                ForEach(AppearanceMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode.rawValue)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 220)
        }
        .card()
    }
}

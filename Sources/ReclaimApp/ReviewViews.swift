import SwiftUI
import ReclaimCore
import QuickLook

struct SmartSettings: View {
    @AppStorage("smartRemovals") private var enabled = true
    @AppStorage("nvidiaReviews") private var aiEnabled = true
    @AppStorage(AIProvider.defaultsKey) private var providerRaw = AIProvider.current.rawValue
    @State private var input = ""
    @State private var saved = false
    @State private var issue: String?

    private var selectedProvider: AIProvider {
        AIProvider(rawValue: providerRaw) ?? AIProvider.current
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "sparkle.magnifyingglass").font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Theme.accent).frame(width: 38, height: 38)
                    .background(Theme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Smart Removals").font(uiFont(14.5, .semibold))
                    Text("Check for game saves, backups, and important files before moving them to the Trash.")
                        .foregroundStyle(Theme.text2).fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Toggle("Smart Removals", isOn: $enabled).labelsHidden()
            }

            if enabled {
                Divider()
                Toggle(isOn: $aiEnabled) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("AI Second Opinion").font(uiFont(13.5, .semibold))
                        Text("Use a local AI CLI (Claude, Agy, Codex) or OpenRouter. Nothing is sent until you click Ask AI.")
                            .foregroundStyle(Theme.text2).fixedSize(horizontal: false, vertical: true)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }

                if aiEnabled {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("AI Provider").font(uiFont(12, .semibold)).foregroundStyle(Theme.text2)

                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                            ForEach(AIProvider.allCases) { provider in
                                providerTile(provider)
                            }
                        }

                        if selectedProvider.isLocalCLI {
                            HStack(spacing: 8) {
                                if let url = selectedProvider.executableURL {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.safe)
                                    Text("Ready at \(shortPath(url.path))")
                                        .font(mono(11))
                                        .foregroundStyle(Theme.text2)
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                } else {
                                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Theme.review)
                                    Text(selectedProvider.installHint)
                                        .foregroundStyle(Theme.text2)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .padding(.top, 2)
                        } else {
                            HStack {
                                SecureField(saved ? "Replace API key" : "OpenRouter API key", text: $input)
                                    .textFieldStyle(.roundedBorder)
                                Button(saved ? "Replace" : "Save key") {
                                    do {
                                        try ReviewKey.save(input)
                                        input = ""
                                        saved = true
                                        issue = nil
                                    } catch { issue = error.localizedDescription }
                                }.disabled(input.isEmpty)
                                Link("Get API key ↗", destination: URL(string: "https://openrouter.ai/keys")!)
                            }
                            Text("You can preview what you’ll share. File contents and full paths stay on your Mac.")
                                .foregroundStyle(Theme.text2)
                        }
                    }
                }
            }

            if saved && (!aiEnabled || selectedProvider == .openRouter) {
                HStack {
                    Label("OpenRouter key saved in Keychain", systemImage: "key.fill").foregroundStyle(Theme.safe)
                    Spacer()
                    Button("Remove key") {
                        do {
                            try ReviewKey.remove()
                            saved = false
                            input = ""
                            issue = nil
                        } catch { issue = error.localizedDescription }
                    }.buttonStyle(.reclaim(.plain)).foregroundStyle(Theme.danger)
                }
            }
            if let issue { Text(issue).foregroundStyle(Theme.review) }
        }
        .font(uiFont(12)).toggleStyle(.switch).card()
        .onAppear {
            if UserDefaults.standard.string(forKey: AIProvider.defaultsKey) == nil {
                providerRaw = AIProvider.current.rawValue
            }
            do { saved = try ReviewKey.read() != nil } catch { issue = error.localizedDescription }
        }
        .onChange(of: aiEnabled) { _, _ in input = "" }
        .onChange(of: enabled) { _, _ in input = "" }
    }

    private func providerTile(_ provider: AIProvider) -> some View {
        let isSelected = selectedProvider == provider
        let installed = provider.isLocalCLI ? (provider.executableURL != nil) : saved

        return Button {
            providerRaw = provider.rawValue
            issue = nil
        } label: {
            HStack(spacing: 8) {
                Image(systemName: provider.isLocalCLI ? "terminal" : "cloud")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(isSelected ? Theme.accent : Theme.text2)
                    .frame(width: 20)

                VStack(alignment: .leading, spacing: 2) {
                    Text(provider.displayName)
                        .font(uiFont(12.5, isSelected ? .semibold : .medium))
                        .foregroundStyle(.primary)
                    Text(provider.isLocalCLI ? (installed ? "Installed" : "Not found") : (saved ? "Key saved" : "API key"))
                        .font(uiFont(10.5))
                        .foregroundStyle(installed ? Theme.safe : Theme.text3)
                }
                Spacer(minLength: 4)
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.accent)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(isSelected ? Theme.accent.opacity(0.12) : Theme.cardHi)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(isSelected ? Theme.accent.opacity(0.6) : Theme.line, lineWidth: isSelected ? 1.25 : 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct ReviewButton: View {
    let file: FoundFile
    var duplicate = false
    var compact = false
    @AppStorage("smartRemovals") private var enabled = true
    @State private var showing = false

    var body: some View {
        if enabled {
            Button("Review", systemImage: "sparkle.magnifyingglass") { showing = true }
                .buttonStyle(.reclaim(size: .small, fill: !compact)).accessibilityLabel("Review " + file.name)
                .sheet(isPresented: $showing) {
                    ReviewSheet(file: file, duplicate: duplicate, context: FileContext(file: file, duplicate: duplicate))
                }
        }
    }
}

private struct ReviewSheet: View {
    let file: FoundFile
    let duplicate: Bool
    let context: FileContext
    @Environment(\.dismiss) private var dismiss
    @AppStorage("nvidiaReviews") private var aiEnabled = true
    @AppStorage(AIProvider.defaultsKey) private var providerRaw = AIProvider.current.rawValue
    @State private var includeName = false
    @State private var preview: URL?
    @State private var result: String?
    @State private var issue: String?
    @State private var job: Task<Void, Never>?

    private var provider: AIProvider {
        AIProvider(rawValue: providerRaw) ?? AIProvider.current
    }

    private var facts: String {
        context.facts + (includeName ? "\nName: " + file.name : "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(nsImage: fileIcon(file.path)).resizable().frame(width: 38, height: 38)
                VStack(alignment: .leading, spacing: 3) {
                    Text(file.name).font(uiFont(16, .semibold)).lineLimit(1).truncationMode(.middle)
                    Text(file.folder).font(mono(11)).foregroundStyle(Theme.text2).lineLimit(1).truncationMode(.middle)
                }
                Spacer()
                Text(FS.format(file.size)).font(mono(12))
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 13) {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(context.kind, systemImage: "magnifyingglass").font(uiFont(14, .semibold))
                            .foregroundStyle(Theme.accent)
                        Text(context.caution)
                        if duplicate {
                            Text("Keep the copy your projects link to, or those links may break.").foregroundStyle(Theme.review)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading).card()
                    if aiEnabled {
                        HStack {
                            Text("What \(provider.shortName) will receive").font(uiFont(13, .semibold))
                            Spacer()
                            Menu {
                                ForEach(AIProvider.allCases) { p in
                                    Button {
                                        providerRaw = p.rawValue
                                        result = nil
                                        issue = nil
                                    } label: {
                                        Text(p.displayName + (p.isAvailable ? "" : " (unavailable)"))
                                    }
                                }
                            } label: {
                                Label(provider.displayName, systemImage: provider.isLocalCLI ? "terminal" : "cloud")
                                    .font(uiFont(11.5, .medium))
                            }
                            .menuStyle(.borderlessButton)
                            .fixedSize()
                        }
                        Text(verbatim: facts).font(mono(11)).foregroundStyle(Theme.text2).textSelection(.enabled)
                        Toggle("Include the file name", isOn: $includeName)
                            .disabled(job != nil)
                            .onChange(of: includeName) { _, _ in result = nil; issue = nil }
                        if let result {
                            Text("The AI’s suggestion may be wrong. Check the file first.").foregroundStyle(Theme.review)
                            AIText(text: result)
                        } else if job != nil {
                            HStack { ProgressView().controlSize(.small); Text("Asking \(provider.shortName)…") }
                        } else {
                            Button("Ask \(provider.shortName)", systemImage: "sparkles", action: ask)
                                .buttonStyle(.reclaim(.primary))
                        }
                        if let issue { Text(issue).foregroundStyle(Theme.review) }
                    }
                }.frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 3)
            }.scrollBounceBehavior(.basedOnSize)
            HStack {
                Button("Quick Look") { preview = URL(fileURLWithPath: file.path) }
                Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: file.path)]) }
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
            }
        }
        .font(uiFont(13)).padding(22).frame(width: 500, height: aiEnabled ? 510 : 330)
        .background(Theme.bg).reclaimControls().quickLookPreview($preview)
        .onDisappear { job?.cancel() }
    }

    private func ask() {
        issue = nil
        let payload = facts
        job = Task {
            defer { job = nil }
            do {
                result = try await AIReview.review(facts: payload, path: file.path)
            } catch {
                issue = (error as? ReviewError ?? .unavailable).localizedDescription
            }
        }
    }
}

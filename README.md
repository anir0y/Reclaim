<div align="center">

# Reclaim

**A native macOS cleaner, storage explorer, and local-AI triage tool.**<br>
See what's using your disk, clear what's safe, and never lose something you meant to keep.

[**Download Latest Release**](https://github.com/anir0y/Reclaim/releases/latest) · macOS 14+ · Apple Silicon & Intel · Free & Open Source

[![Latest Release](https://img.shields.io/github/v/release/anir0y/Reclaim?label=release&color=0D9488)](https://github.com/anir0y/Reclaim/releases/latest)
[![Platform: macOS 14+](https://img.shields.io/badge/platform-macOS%2014%2B-black)](https://github.com/anir0y/Reclaim)
[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-blue)](LICENSE)

</div>

---

## Highlights

- **Trash-First Safety:** Nothing is deleted outright. Removed items move to the macOS Trash and can be restored individually or by session from **Recently Removed**.
- **Hold to Confirm:** Destructive actions require a deliberate press-and-hold rather than a stray click.
- **Home-Folder Scoped:** System directories and key user folders (`Documents`, `Desktop`, `Library`) are protected, and the **Never Touch** list locks down anything else you want excluded.
- **Storage Map (Treemap & Sunburst):** Switch between proportional **Treemap** and radial **Sunburst** views with live filtering, quick Finder/Trash hover actions, and `1y+` stale-folder indicators.
- **Local AI Triage (No API Key Needed):** Supports **Claude CLI (`claude`)**, **Agy CLI (`agy`)**, and **Codex CLI (`codex`)** directly on your Mac — plus optional **OpenRouter** API support stored in Keychain.
- **Developer & Game Aware:** Detects stale build/dependency folders across 20+ ecosystems (`node_modules`, `.next`, `target`, `.build`, `Pods`, Unity/Unreal, etc.) and launcher-managed games (Steam, CrossOver, Heroic, Prism, Whisky, Obelisk).
- **Native SwiftUI + CLI:** Automatic Light & Dark mode (plus System/Light/Dark picker), Menu Bar monitor, global `⌥⌘R` hotkey, and bundled `reclaim` CLI.

---

## Install from Release

1. Download **`Reclaim-<version>.dmg`** from the [Releases](https://github.com/anir0y/Reclaim/releases/latest) page.
2. Open the DMG and drag **Reclaim** into **Applications**.
3. Launch **Reclaim** (press `⌥⌘R` anytime to summon the main window).

> **Gatekeeper note (unnotarized open-source build):** If macOS says it cannot verify Reclaim, click **Done**, then open **System Settings → Privacy & Security**, scroll down, and click **Open Anyway** next to Reclaim. You only need to do this once.

> **Optional Full Disk Access:** Grant Reclaim Full Disk Access in **System Settings → Privacy & Security → Full Disk Access** to inspect protected locations such as iPhone backups.

---

## Build from Source

Reclaim builds directly from Swift Package Manager with zero third-party Swift package dependencies.

### Prerequisites

- **macOS 14 (Sonoma) or later**
- **Xcode** or **Xcode Command Line Tools** (`xcode-select --install`)
- *(Optional)* **7-Zip** for the Compress / Archives feature:
  ```bash
  brew install sevenzip
  ```

### 1. Clone the Repository

```bash
git clone https://github.com/anir0y/Reclaim.git
cd Reclaim
```

### 2. Build `Reclaim.app`

For a **fast local Apple Silicon build**:

```bash
ARCHS=arm64 scripts/build.sh
```

For a **Universal build (Apple Silicon + Intel)**:

```bash
scripts/build.sh
```

This compiles `ReclaimApp` and the `reclaim` CLI in release mode, renders `Reclaim.icns`, bundles `Reclaim.app` in the project root, and ad-hoc signs it with a stable identifier (`local.reclaim`) so macOS preserves your privacy permissions across rebuilds.

### 3. Launch the App

```bash
open Reclaim.app
```

Or copy it to `/Applications`:

```bash
cp -R Reclaim.app /Applications/
open /Applications/Reclaim.app
```

### 4. Build a Distributable `.dmg`

```bash
ARCHS=arm64 scripts/make-dmg.sh   # Apple Silicon DMG
# or
scripts/make-dmg.sh               # Universal DMG
```

This creates:
- `dist/Reclaim-<version>.dmg`
- `dist/Reclaim-<version>.dmg.sha256`

### 5. Run Tests

Running the `XCTest` suite requires full Xcode installed (`xcode-select -s /Applications/Xcode.app`):

```bash
swift test
```

---

## Command Line (`reclaim`)

Link the bundled CLI into your `PATH`:

```bash
ln -s /Applications/Reclaim.app/Contents/Resources/reclaim /usr/local/bin/reclaim
```

```bash
reclaim scan                 # read-only cleanup report
reclaim clean --dry-run      # preview what would move to Trash
reclaim clean                # move safe categories to Trash (asks first)
reclaim clean node-modules   # clean specific review categories by ID
reclaim history              # list recently removed items
reclaim putback last         # restore the last removed item
reclaim status               # disk, memory, and permission status
```

Add `--json` to `scan`, `clean`, or `history` for scripting.

---

## Local AI Setup

Open **Settings → Smart Removals** to choose your AI provider:

| Provider | How it runs | Requirement |
|---|---|---|
| **Claude CLI** | Local non-interactive (`claude -p`) | `claude` installed in PATH / `~/.local/bin` |
| **Agy CLI** | Local non-interactive (`agy -p`) | `agy` installed in PATH / `~/.local/bin` |
| **Codex CLI** | Local read-only (`codex exec`) | `codex` installed in PATH / `/opt/homebrew/bin` |
| **OpenRouter** | Cloud API | API key stored in macOS login Keychain |

Nothing is ever sent automatically — AI review only runs when you explicitly click **Ask Claude / Agy / Codex / OpenRouter**, and you can preview the exact metadata payload first.

---

## Author

**Animesh Roy** ([@anir0y](https://github.com/anir0y))

- GitHub: [github.com/anir0y](https://github.com/anir0y)
- X: [x.com/anir0y](https://x.com/anir0y)

## License

Reclaim is free software licensed under the [GNU General Public License v3.0](LICENSE).

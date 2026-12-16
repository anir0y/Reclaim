<div align="center">

# Reclaim

**A native macOS & Windows cleaner, storage explorer, and local-AI triage tool.**<br>
See what's using your disk, clear what's safe, and never lose something you meant to keep.

[**Download Latest Release**](https://github.com/anir0y/Reclaim/releases/latest) · macOS 14+ & Windows 10/11 · Free & Open Source

[![Latest Release](https://img.shields.io/github/v/release/anir0y/Reclaim?label=release&color=0D9488)](https://github.com/anir0y/Reclaim/releases/latest)
[![Platform: macOS 14+ | Windows 10/11](https://img.shields.io/badge/platform-macOS%2014%2B%20%7C%20Windows%2010%2F11-black)](https://github.com/anir0y/Reclaim)
[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-blue)](LICENSE)

</div>

---

## Highlights

- **Trash / Recycle-Bin-First Safety:** Nothing is deleted outright. Removed items move to the macOS Trash or Windows Recycle Bin and can be restored individually or by session from **Recently Removed**.
- **Hold to Confirm:** Destructive actions require a deliberate press-and-hold rather than a stray click.
- **Home-Folder Scoped:** System directories and key user folders (`Documents`, `Desktop`, `Library` / `AppData`) are protected, and the **Never Touch** list locks down anything else you want excluded.
- **Storage Map (Treemap & Sunburst):** Switch between proportional **Treemap** and radial **Sunburst** views with live filtering, quick Finder/Explorer & Trash hover actions, and `1y+` stale-folder indicators.
- **Local AI Triage (No API Key Needed):** Supports **Claude CLI (`claude`)**, **Agy CLI (`agy`)**, and **Codex CLI (`codex`)** directly on your machine — plus optional **OpenRouter** API support.
- **Developer & Game Aware:** Detects stale build/dependency folders across 20+ ecosystems (`node_modules`, `.next`, `target`, `.build`, `Pods`, Unity/Unreal, etc.) and launcher-managed games (Steam, Epic Games, GOG Galaxy, Xbox, CrossOver, Heroic, Prism, Whisky, Obelisk).
- **Native UI + Bundled CLI:** Automatic Light & Dark mode (plus System/Light/Dark picker), Menu Bar / System Tray monitor, global hotkey (`⌥⌘R` on macOS, `Ctrl+Alt+R` on Windows), and bundled `reclaim` / `reclaim.exe` CLI.

---

## Install from Release

### macOS

1. Download **`Reclaim-<version>.dmg`** from the [Releases](https://github.com/anir0y/Reclaim/releases/latest) page.
2. Open the DMG and drag **Reclaim** into **Applications**.
3. Launch **Reclaim** (press `⌥⌘R` anytime to summon the main window).

> **Gatekeeper note (unnotarized open-source build):** If macOS says it cannot verify Reclaim, click **Done**, then open **System Settings → Privacy & Security**, scroll down, and click **Open Anyway** next to Reclaim. You only need to do this once.

> **Optional Full Disk Access:** Grant Reclaim Full Disk Access in **System Settings → Privacy & Security → Full Disk Access** to inspect protected locations such as iPhone backups.

### Windows (10 / 11)

1. Download **`Reclaim_<version>_x64-setup.exe`** (or **`Reclaim_<version>_x64_en-US.msi`**) from the [Releases](https://github.com/anir0y/Reclaim/releases/latest) page.
2. Run the installer and launch **Reclaim** (press `Ctrl+Alt+R` anytime or click the System Tray icon to summon the main window).
3. *(Optional)* Download **`reclaim.exe`** from the same release if you want the standalone CLI.

> **Windows SmartScreen note (unsigned open-source build):** If Windows Defender SmartScreen shows *"Windows protected your PC"*, click **More info** → **Run anyway**.

> **Optional 7-Zip support:** Install 7-Zip for the Compress / Archives feature:
> ```powershell
> winget install 7zip.7zip
> ```

---

## Build from Source

### macOS (SwiftUI)

Reclaim for macOS builds directly from Swift Package Manager with zero third-party Swift package dependencies.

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

### Windows (Tauri v2 · Rust + React)

Reclaim for Windows lives in [`windows/`](windows) and is built with Tauri v2, Rust, and React/TypeScript (using Windows' built-in WebView2).

#### Prerequisites

- **Windows 10 / 11** with **Microsoft Visual Studio C++ Build Tools** (or macOS for local UI preview)
- **Rust** (`rustup.rs`) and **Node.js 22+**
- *(Optional)* **7-Zip** (`winget install 7zip.7zip`)

#### Run in Development

```powershell
cd windows
npm install
npm run tauri dev
```

#### Build Windows Installers (`.exe` & `.msi`) + `reclaim.exe` CLI

```powershell
cd windows
npm ci
npx tauri build
cargo build --manifest-path src-tauri/Cargo.toml --release --bin reclaim
```

Outputs:
- `windows/src-tauri/target/release/bundle/nsis/Reclaim_<version>_x64-setup.exe`
- `windows/src-tauri/target/release/bundle/msi/Reclaim_<version>_x64_en-US.msi`
- `windows/src-tauri/target/release/reclaim.exe`

#### Run Windows Tests

```powershell
cd windows
npm run build
cargo test --manifest-path src-tauri/Cargo.toml
```

---

## Command Line (`reclaim` / `reclaim.exe`)

**macOS:** Link the bundled CLI into your `PATH`:

```bash
ln -s /Applications/Reclaim.app/Contents/Resources/reclaim /usr/local/bin/reclaim
```

**Windows:** Download `reclaim.exe` from the [Releases](https://github.com/anir0y/Reclaim/releases/latest) page (or build it from `windows/src-tauri`) and place it in a folder on your `PATH`.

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

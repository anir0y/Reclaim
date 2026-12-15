# Reclaim

**A native Mac cleaner and storage monitor.**
See what is using your disk, clear what is safe, and never lose something you meant to keep.

- macOS 14 or later (Apple silicon & Intel)
- Native SwiftUI with automatic Light & Dark mode
- Includes a menu bar monitor, main window, and `reclaim` CLI

## Highlights

- **Trash-first safety:** Nothing is deleted outright — removed items move to the Trash and can be restored from Recently Removed.
- **Hold to confirm:** Destructive actions require a deliberate press-and-hold rather than an accidental click.
- **Home-folder scoped:** System folders and key user directories are protected, and the Never Touch list keeps anything else safe.
- **Developer & game aware:** Detects build artifacts across 20+ ecosystems and launcher-managed game installs (Steam, CrossOver, Heroic, Prism, Whisky, Obelisk).

## Build from Source

```bash
scripts/build.sh        # builds Reclaim.app
scripts/make-dmg.sh     # builds dist/Reclaim-<version>.dmg
```

## Command Line

Link the bundled CLI into your `PATH`:

```bash
ln -s /Applications/Reclaim.app/Contents/Resources/reclaim /usr/local/bin/reclaim
```

```bash
reclaim scan                 # read-only report
reclaim clean --dry-run      # preview what would move to Trash
reclaim clean                # move safe categories to Trash
reclaim history              # recently removed items
reclaim putback last         # restore the last removed item
reclaim status               # disk, memory, and permission status
```

## Author

**Animesh Roy** ([@anir0y](https://github.com/anir0y))
- GitHub: [github.com/anir0y](https://github.com/anir0y)
- X: [x.com/anir0y](https://x.com/anir0y)

## License

Licensed under the [GNU General Public License v3.0](LICENSE).

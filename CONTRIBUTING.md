# Contributing to Reclaim

Thanks for helping make **Reclaim** better!

## Build & Test

```bash
ARCHS=arm64 scripts/build.sh   # fast Apple Silicon build -> Reclaim.app
scripts/build.sh               # universal build (arm64 + x86_64)
scripts/make-dmg.sh            # package dist/Reclaim-<version>.dmg
swift test                     # run ReclaimTests (requires full Xcode)
```

## Ground Rules

- **Safety first:** Reclaim moves items to the Trash and never deletes outright without explicit hold-to-confirm, scopes scans inside the home folder, and always respects the **Never Touch** list.
- **Conservative defaults:** New cleanup rules should be `review`-only unless the files are strictly regenerable caches.
- **Project-aware detection:** Detect build folders by their companion project files, never by folder name alone.

## Cutting a Release

1. Update `VERSION` and add release notes to `CHANGELOG.md`.
2. Commit and push to `main`.
3. Tag the release and push the tag — GitHub Actions will automatically build and publish the `.dmg` and `.sha256` checksum:

```bash
git tag -a v1.0.0 -m "Reclaim 1.0.0"
git push origin v1.0.0
```

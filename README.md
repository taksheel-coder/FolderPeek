# FolderPeek

A small macOS Quick Look extension that lets you press Spacebar on a folder in Finder to see what's inside.

[![Download for macOS](https://img.shields.io/badge/Download-FolderPeek.dmg-0A84FF?style=for-the-badge&logo=apple&logoColor=white)](https://github.com/taksheel-coder/FolderPeek/releases/latest/download/FolderPeek.dmg)
![macOS 13+ Universal](https://img.shields.io/badge/macOS-13%2B%20(Apple%20Silicon%20%26%20Intel)-333333?style=flat-square)
![MIT License](https://img.shields.io/badge/License-MIT-blue?style=flat-square)

![FolderPeek preview](assets/preview.jpg)

## What it does

- Shows folder contents right in Quick Look when you press Spacebar on a folder in Finder.
- Switches between list and icon grid views.
- Renders real thumbnails for images and videos instead of generic file icons.
- Calculates total folder size asynchronously with depth and item caps so huge folders (like `node_modules` or `DerivedData`) don't stall Quick Look.
- Lets you filter, sort by name/size/date/kind (folders stay on top), and toggle hidden dotfiles.
- Shows a compact inspector strip on click with full path, size, permissions, Copy Path, and Reveal in Finder.
- Previews `README.md` inline when a folder has one.
- Runs sandboxed with no network access and no Accessibility permissions.
- Stays out of the Dock, Cmd+Tab, and launchers (`LSUIElement`).

## Install

1. Click the **Download** button above (or grab `FolderPeek.dmg` from [Releases](https://github.com/taksheel-coder/FolderPeek/releases/latest)).
2. Open the DMG and drag `FolderPeek.app` into `Applications`.
3. Because this build is ad-hoc signed rather than notarized with a paid Apple Developer ID, run this once if macOS refuses to open it:
   ```bash
   xattr -cr /Applications/FolderPeek.app
   ```
4. Launch `FolderPeek.app` once so macOS registers the extension.
5. Open **System Settings → General → Login Items & Extensions → Quick Look** and turn on **FolderPeek Quick Look**.
   (On macOS 13/14, it's under **System Settings → Privacy & Security → Extensions → Quick Look**.)
6. If Finder doesn't pick it up immediately, click **Reset Cache** inside the app or run:
   ```bash
   qlmanage -r && qlmanage -r cache
   ```

## Build from source

Open `FolderPeek.xcodeproj` in Xcode and run the `FolderPeek` scheme, or build from Terminal:

```bash
xcodebuild -project FolderPeek.xcodeproj \
  -scheme FolderPeek \
  -configuration Release \
  CODE_SIGN_IDENTITY="-" \
  CODE_SIGNING_ALLOWED=YES \
  build
```

If you want shared settings between the host app and extension across processes, select your Apple Development Team under **Signing & Capabilities** for both `FolderPeek` and `FolderPeekExtension`.

## Notes

- **Memory usage:** The Quick Look extension is loaded by macOS only when you press Spacebar on a folder. You can even quit `FolderPeek.app` completely and previews will keep working.
- **Window position:** Finder controls where the Quick Look panel opens and remembers the last place you dragged it. If it gets stuck in a corner, run `killall Finder` to reset it to the center.
- **Permissions:** Protected system or TCC folders show a clear access-restricted message instead of failing.

## License

[MIT](LICENSE)

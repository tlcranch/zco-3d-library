# Building the Windows application

These steps are for developers. End users should download the Setup EXE from Releases.

## Requirements

- Windows x64 with Windows PowerShell 5.1 and .NET available.
- Node.js 24 and npm available on `PATH`.
- Internet access to download build dependencies and the Electron/build runtime on first use.

From the repository root:

```powershell
npm ci
npm start
```

To package an unpacked application or build the installer:

```powershell
npm run pack
npm run dist
```

Installer output: `dist/ZCo3DLibrary-Setup-0.6.3-x64.exe`.

Dependency versions are pinned in `package-lock.json`. Do not commit `node_modules` or `dist`. Preserve the UTF-8 BOM in helper PowerShell scripts for Windows PowerShell 5.1 compatibility. The renderer does not use `helper-config.js` in desktop mode.

## Architecture

- `main.cjs`: Electron main process, lifecycle, native actions, and allowlisted IPC.
- `preload.cjs`: Narrow renderer bridge, with context isolation.
- `renderer/`: Local HTML/CSS/JavaScript UI and branding assets.
- `helper/`: Bundled PowerShell/C# scanner, previews, saved data, and file operations.
- `step-preview.cjs` and `step-worker.cjs`: Local STEP conversion using `occt-import-js`.
- `build/icon.ico`: Installer/application icon; this is a source asset and must be committed.

Node integration is off in the renderer, context isolation and sandboxing are on, and remote UI navigation is blocked. The helper runs independently of the installation directory and stores personal data outside it.

The first desktop builds are unsigned. Publisher code signing requires an approved signing identity and separately configured build credentials. Never commit signing certificates, private keys, or credentials.

## Isolated manual test mode

Use an absolute test-data path to keep tests separate from your personal library:

```powershell
& '.\dist\win-unpacked\Z-Co 3D Library.exe' '--zco-test-data=C:\ZCoTest\Data'
```

App/Explorer launching is disabled in this mode, but **file operations remain real**. Scan only synthetic fixture files in dedicated test folders. Do not select personal models for copy/move/delete testing.

Check scanning, preview formats, invalid-file warnings, selection across pages, confirmation/cancellation, saved-state persistence, backup import/export, and helper cleanup. Test the installer and uninstaller in an isolated Windows account or VM before public distribution.

See [third-party notices](../THIRD-PARTY-NOTICES.txt) for dependency licensing information. A source build does not remove redistribution obligations for bundled dependencies.

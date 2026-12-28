# Installation, updates, and removal

## Install

Requires 64-bit Windows 10/11 with Windows PowerShell 5.1 and .NET available. Node.js is needed only by developers building the source.

1. Download `ZCo3DLibrary-Setup-0.6.3-x64.exe` from the repository's Releases assets.
2. Close older library windows, including the browser prototype.
3. Run Setup and follow the prompts. The default installs for the current Windows user.
4. Launch **Z-Co 3D Library** from Start Menu or its desktop shortcut.

The installer is unsigned. Windows may display an unknown-publisher or SmartScreen warning. Verify the source of your download; do not disable Windows security settings as an installation step.

## Verify the file

Download the release's `SHA256SUMS.txt`. In the folder containing the installer:

```powershell
Get-FileHash .\ZCo3DLibrary-Setup-0.6.3-x64.exe -Algorithm SHA256
```

Compare the reported hash with `SHA256SUMS.txt`, ignoring letter case. A match checks the file against the published checksum; it does not authenticate the publisher.

## Update

Close the app, install the newer release to the same application location, then reopen it. Automatic updating is not configured. Library data is stored separately from the app installation and is retained.

The desktop version reads the existing `%LOCALAPPDATA%\ThreeDFileLibrary\Data` format. If your favorites are still stored only in an older browser version, export a library backup from that version and import it into the desktop app. Electron cannot directly read Chrome/Edge local storage.

## Uninstall

Use **Windows Settings → Apps → Installed apps → Z-Co 3D Library → Uninstall**. This removes the application and its installer-managed shortcuts. Personal library data is retained. Older browser-prototype files are separate and are not automatically removed.

## Back up

Use **Export library backup** for favorites, collections, and display mode. Model files and the scan index are not included in that export. Back up models separately. For a full local library-state backup, close the app before copying its `Data` folder.

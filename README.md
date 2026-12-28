<p align="center"><img src="renderer/zco-logo.png" width="100" alt="Z-Co"></p>

# Z-Co 3D Library

**Find, preview, and organize your local 3D printing files in one Windows desktop app.**

Z-Co 3D Library turns folders of models into a searchable visual gallery. Browse thumbnails, inspect a model, open it in an installed slicer, and organize files without uploading your collection to a cloud service.

**Current release: v0.6.3 · Windows x64 · Preview · Unsigned installer**

[**Download Windows installer v0.6.3**](https://github.com/tlcranch/zco-3d-library/releases/download/v0.6.3/ZCo3DLibrary-Setup-0.6.3-x64.exe) · [All releases](https://github.com/tlcranch/zco-3d-library/releases)

## Download and install

1. Open this repository's **Releases** section.
2. Expand **Assets** and download **`ZCo3DLibrary-Setup-0.6.3-x64.exe`**.
3. Close any older Z-Co 3D Library window or browser version, then run Setup.
4. Launch **Z-Co 3D Library** from the desktop or Start Menu.

You do **not** need the GitHub **Source code (zip)** download to install the app. No Node.js, separate browser setup, or `Install.cmd` is needed for the installer.

The installer is currently **not digitally signed**. Windows may show an unknown-publisher or SmartScreen warning. Download only from a source you trust; [checksums](SHA256SUMS.txt) identify the installer associated with this source bundle, but do not replace publisher signing.

See [installation and updating](docs/INSTALLATION.md) for requirements, verification, updates, and uninstalling.

## What it does

- **Visual gallery:** Grid/List views, search, file-type filters, and folder navigation.
- **3D previews:** STL, OBJ, supported 3MF mesh builds, and STEP/STP surface previews. Drag to rotate and scroll to zoom.
- **Favorites and collections:** Virtual organization saved on your PC, with backup export/import.
- **Bulk file actions:** Individual checkboxes, Select this page, or Select all results. Selection shows count and total size.
- **Move, copy, and delete:** Review file locations and destination before confirming. Destination conflicts are blocked; completed and failed actions are reported.
- **New folders:** Choose or create a destination when organizing files.
- **Open in a slicer:** Choose from detected compatible apps such as Creality Print, Flash Studio, and OrcaSlicer, or use the Windows default app.
- **Large STL previews:** An optional simplified preview helps identify files that exceed the normal preview limit.

## First use

1. Open **Scan / manage folders** and add your model folders.
2. Choose **Scan folders**. Narrow folders are usually faster than scanning an entire drive.
3. Select a model card to open its centered preview and file actions.
4. Use stars for favorites, or create a collection with **+** and add models from their preview.

**Select all results includes all pages of the current filter**, not just the visible cards. Selections outside the current filter are noted in the selection bar. Review the full selection before file operations.

Creating a collection does not copy or move models. Creating a destination folder is an immediate action, even if you later cancel a move or copy.

## Requirements and limits

- 64-bit Windows 10 or Windows 11, with Windows PowerShell 5.1 and .NET available.
- No account required. The installer bundles the desktop runtime.
- This is a model viewer/organizer, not a slicer, mesh repair tool, CAD editor, or printer controller.
- Preview support varies by format and complexity. STEP/STP input is limited to 64 MB and 1,000,000 converted triangles; curved surfaces are approximated.
- Supported 3MF previews display meshes and component transforms, not all slicer project metadata, colors, or materials. Invalid or blocked XML content is explained without disabling protections.
- Simplified large-STL previews may omit fine features; their measurements describe an approximation.
- Online-only files are not automatically downloaded during scanning. Preview may request permission to download a model. Other apps may download it when opened.
- Move/copy affects the selected files only. OBJ textures, material files, and other companions must be selected separately.
- No automatic updater is configured in this preview. Install newer releases manually.

## Your files and saved library

Models remain at their original locations until you explicitly move, copy, or delete them. Delete uses the Windows Recycle Bin. A mid-operation failure stops the remaining batch; completed changes are not automatically undone.

The saved index, thumbnails, favorites, and collections are under:

```text
%LOCALAPPDATA%\ThreeDFileLibrary\Data
```

The folder retains the prototype's name for compatibility. **Uninstall retains personal library data.** Use **File → Open library data folder** to find it.

Library backups export favorites, collections, and display mode—not model files or the complete scan index. Back up your models separately. See [privacy and local storage](docs/PRIVACY.md).

## Help and feedback

Check [troubleshooting](docs/TROUBLESHOOTING.md). For a reproducible bug, use the repository's **Issues** tab and include your app version, Windows version, and steps. Remove private paths from screenshots and logs. Only share sample models you have permission to distribute.

Z-Co website: [zcohtk.com](https://zcohtk.com/).

## Source and licensing

Developers can follow the [build guide](docs/BUILDING.md). End users should use the Setup EXE from Releases.

The app package currently declares `UNLICENSED`; this repository does not add an open-source license. See [licensing status](LICENSING.md) and [third-party notices](THIRD-PARTY-NOTICES.txt). Third-party components retain their respective licenses.

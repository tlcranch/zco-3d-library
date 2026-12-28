# Z-Co 3D Library v0.6.3 — Windows desktop preview

Browse, preview, and organize your local 3D printing models in a Z-Co-branded Windows app.

## Download

Under **Assets**, download **ZCo3DLibrary-Setup-0.6.3-x64.exe** and run it. The automatically generated Source code ZIP/TAR downloads are for developers and are not the Windows installer.

This is an **unsigned preview** for Windows x64. Windows may show an unknown-publisher or SmartScreen warning. No Node.js installation, account, or manual helper startup is required.

## Included in this preview

- Searchable thumbnail gallery with Grid/List views and folder navigation.
- STL, OBJ, supported 3MF, and STEP/STP previews.
- STEP/STP models and supported thumbnails can appear in the gallery; complex or invalid models may not have a thumbnail.
- Clear warnings for invalid or blocked 3MF content.
- Centered model preview with rotation and zoom.
- Favorites/collections saved on your PC, with backup export/import.
- Multi-select, separate page/all-results selection, file counts, and total size.
- Confirmed Move/Copy/Delete actions, destination-folder creation, and per-file results.
- Compatible installed-app picker for opening models in a slicer or other default app.
- Optional simplified previews for very large STL files.

## Updating

Close the existing app or browser version, run Setup, then reopen Z-Co 3D Library. Existing saved library data in `%LOCALAPPDATA%\ThreeDFileLibrary\Data` is retained. Do not use the desktop and older browser versions concurrently on the same library.

## Limits

Previews are for inspection, not editing or mesh repair. STEP/STP conversion is limited to 64 MB and 1,000,000 triangles; curves are approximated. Simplified STL previews can lose detail. Colors and slicer-specific project metadata are not fully represented.

File operations affect selected files, not automatically their texture/material companions. Existing destination files are not overwritten. If a batch fails partway through, completed changes remain applied.

## Verify the installer

Download **SHA256SUMS.txt** with the installer. In PowerShell, run:

```powershell
Get-FileHash .\ZCo3DLibrary-Setup-0.6.3-x64.exe -Algorithm SHA256
```

Compare the result with the checksum file. A matching checksum checks file integrity; it is not a publisher signature.

Please report reproducible issues in this repository after removing personal paths and private model data.

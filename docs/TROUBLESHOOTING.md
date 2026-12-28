# Troubleshooting

## I downloaded a ZIP but cannot install

GitHub generates source-code ZIP/TAR downloads automatically. For installation, choose the release asset named `ZCo3DLibrary-Setup-0.6.3-x64.exe`.

## No models appear

Open **Scan / manage folders**, add an existing model folder, and scan. Clear search/type filters and return to **All models**. A whole-drive scan may take longer than scanning a small folder. Inaccessible folders and online-only files can affect results.

## A thumbnail is blank or only shows a file extension

Thumbnails are loaded on demand for supported local models. Open the model to try its full preview. Large models can gain a thumbnail after opening their preview. Unsupported, damaged, online-only, or overly complex files may have no thumbnail.

## A 3MF cannot be previewed

Some projects contain invalid mesh references or unsupported slicer-specific data. Circular component references and prohibited XML definitions are deliberately blocked. Keep the protections enabled. If you trust the source and your slicer can open it, try exporting a fresh 3MF or STL. Do not assume every 3MF contains a printable mesh.

Development fixtures named `Cyclic invalid.3mf` and `DTD invalid.3mf` are intentionally invalid tests, not working sample models. Do not scan a development workspace unless you want its fixtures included.

## A large STL or STEP cannot be previewed

For STL, use the offered large-file or simplified-preview option. Simplification may remove fine detail. STEP/STP has a 64 MB input and 1,000,000 converted-triangle limit. Use **Open** to try an appropriate CAD app or slicer for files beyond preview limits.

## Moving/copying reports a conflict

Nothing is overwritten. Check whether a destination file already exists or multiple selected source files share the same name. Choose another destination, organize into separate folders, or reduce the selection. Finish or cancel an active scan first.

## A batch stopped partway through

Read the per-file results. Completed changes remain applied; failed or unattempted files need review. Check access permissions, disk space, cloud availability, and whether another app has a file open. Rescan the relevant folders if locations appear stale. Review the report before retrying; do not assume nothing changed.

## The library service did not start

Close and reopen the app. Check that Windows PowerShell 5.1 is available and that organizational policy allows the bundled helper. Use **File → Open library data folder** when available. Diagnostic files include `desktop-helper.log` and `desktop-error.log` in `%LOCALAPPDATA%\ThreeDFileLibrary\Data`. Report the error rather than disabling security software.

## Reporting a bug

Include the app version, Windows version, file format, approximate size, steps, and expected/actual behavior. Redact usernames, full paths, serial numbers, or other private details in logs and screenshots. Do not upload private models or files you cannot redistribute.

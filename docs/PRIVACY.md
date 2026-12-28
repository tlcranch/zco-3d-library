# Local files and storage

Z-Co 3D Library is designed for local files. The app has no built-in account, cloud-library sync, or automatic model uploader. Previewing happens locally. Launching an external slicer or CAD app may involve that app's own network/cloud behavior.

The local Windows helper listens on loopback and uses an authentication token. The desktop renderer does not receive the helper token. Model file contents are read when needed for preview, thumbnails, or explicitly requested file operations.

## Saved information

The application stores data under `%LOCALAPPDATA%\ThreeDFileLibrary\Data`, including:

- Indexed filenames, full paths, sizes, and modification dates.
- Thumbnail images.
- Favorites, collection names, and model-path membership.
- Runtime state and diagnostic logs that may include file paths or errors.

Electron also stores desktop/browser-profile information in its normal user-data directory. The app does not provide application-level encryption for these records; access depends on Windows account and filesystem permissions.

**Export library backup includes file paths and collection names.** It does not include models or the full scan index. Review backups and logs before sharing them. Do not commit personal app data or runtime token files to GitHub.

Uninstall retains personal library data. Removing it afterward is a separate user action; back it up first if needed.

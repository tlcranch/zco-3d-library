# GitHub upload checklist for the owner

## 1. Repository files

Extract the GitHub-ready archive locally. Upload the **contents** of its `ZCo3DLibrary-GitHub-Ready-v0.6.3` folder to the repository root, preserving folders. Do not upload the ZIP as the project's only source file.

Use **Add file → Upload files** or GitHub Desktop. Include the dotfiles `.gitignore` and `.gitattributes` as well as the source folders, `package.json`, `package-lock.json`, and documents. The root `README.md` becomes the repository's front page.

Do not upload installers, `node_modules`, `dist`, personal models, app data, logs, tokens, or signing credentials. `.gitignore` helps Git-based uploads; a browser upload still needs you to select the correct files yourself.

## 2. Create a release

In **Releases**, choose **Draft a new release**:

- Tag: `v0.6.3`
- Title: `Z-Co 3D Library v0.6.3 — Windows preview`
- Description: paste the contents of `RELEASE-NOTES-v0.6.3.md`.
- Select **This is a pre-release** for this unsigned preview.

Attach these release assets:

1. `ZCo3DLibrary-Setup-0.6.3-x64.exe` — the existing installer, uploaded directly; no ZIP needed.
2. `SHA256SUMS.txt` — included in this source folder and verified against that installer.

Save the draft and check it before clicking Publish. People installing the app should download the Setup EXE, not GitHub's automatically generated source ZIP/TAR.

GitHub reference: [creating releases](https://docs.github.com/en/repositories/releasing-projects-on-github/managing-releases-in-a-repository).

## 3. Before making source public

Review [LICENSING.md](../LICENSING.md). This bundle preserves the existing `UNLICENSED` status; it does not choose an open-source license or new end-user license terms on your behalf. Choose and approve terms appropriate to how you want others to use the app and source. Review third-party redistribution requirements separately.

Review repository visibility. Private repositories/releases require access permission; choose public visibility if the general public should be able to download without an invitation.

Check the repository for private paths and data, then check the release assets, version number, download instructions, checksum, and unsigned-preview notice. Do not present the build as digitally signed or as tested on every Windows PC.

## 4. Share the release link

After publishing, copy the release page's URL and share it. You can also add that actual URL near the top of `README.md`. No repository owner/name or download URL has been guessed in this bundle.

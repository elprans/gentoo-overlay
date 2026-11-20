# google-antigravity-cli

The overlay carries GURU's Antigravity CLI ebuild so `agy` can follow upstream releases ahead of GURU.

The ebuild is GURU's unchanged except for the version and `EXECUTION_ID`: [[dev-util/google-antigravity-cli/google-antigravity-cli-1.5.13.ebuild]] fetches Google's prebuilt `agy` from `storage.googleapis.com/antigravity-public`, whose path joins the version and a build execution ID.

## Version bumps

Each release's execution ID and digest come from the official installer's manifests.

`https://antigravity-cli-auto-updater-974169037036.us-central1.run.app/manifests/linux_arm64.json` and `linux_amd64.json`, which `https://antigravity.google/cli/install.sh` reads, name the stable version, its download URL, whose path carries the execution ID, and a SHA-512. Copy the ebuild under the new version, set `EXECUTION_ID`, regenerate the Manifest, and check its SHA-512 entries against both manifests.

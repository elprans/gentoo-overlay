# miniserve

Miniserve 0.35.0 builds from upstream source with a local `--open` flag and crates from an overlay release bundle; it is not packaged in the main tree or GURU.

## Packaging

[[www-servers/miniserve/miniserve-0.35.0.ebuild]] installs the `miniserve` binary, its shell completions, generated man page, and upstream's `miniserve@.service` template unit.

The `tls` USE flag, on by default, maps to upstream's `tls` Cargo feature, which serves HTTPS through rustls with the ring backend; the ebuild disables Cargo's default features and enables it only through USE. Completions and the man page come from the built binary's `--print-completions` and `--print-manpage`. The test phase runs only the binary's unit tests, since the integration tests start servers on local ports.

## Local patches

[[www-servers/miniserve/files/miniserve-0.35.0-open-browser.patch]] adds `--open` (or `MINISERVE_OPEN`), which opens the served URL in the browser at startup.

Once the listeners are bound, [[miniserve:src/main.rs#open_browser]] runs `xdg-open`, or `open` on macOS, detached, so the browser's first request waits in the listen backlog. [[miniserve:src/main.rs#browser_url]] picks the loopback URL when the server listens on one, and otherwise the first displayed URL. A missing or failing opener is logged and serving continues. In devm guests, `xdg-open` opens the link on the Mac.

Unit tests for the URL choice run in the ebuild's test phase. `tests/open.rs`, run from the source checkout, puts a fake `xdg-open` first on PATH and checks that it receives the URL only with `--open`.

## Source checkout

The `miniserve` external source resolves through `~/dev/mirrors/miniserve` on this machine.

[[lat.md/lat.md]] pins upstream v0.35.0. The ignored `lat.md/config.local.yaml` selects the local checkout and the patched commit on `elprans/patches-0.35.0`. Follow [[ebuilds#Patch maintenance]] when bumping: rebase the commit onto the new tag, export it with `git format-patch`, and refresh [[miniserve#Dependency bundle]].

## Dependency bundle

Registry crates are bundled with `pycargoebuild` and published as a versioned GitHub release asset, following [[codex#Dependency bundle]].

The bundle holds every registry crate from upstream's 0.35.0 lockfile under `cargo_home/gentoo`. `CRATES` stays empty, and `pycargoebuild` refreshes dependency licenses in the existing ebuild. Generate it from a checkout of the release tag:

```sh
pycargoebuild --write-crate-tarball --no-manifest \
  --distdir /tmp/miniserve-distfiles \
  --input www-servers/miniserve/miniserve-0.35.0.ebuild \
  --crate-tarball-path /tmp/miniserve-distfiles/miniserve-0.35.0-deps.tar.xz \
  /tmp/miniserve-src
```

[The release](https://github.com/elprans/gentoo-overlay/releases/tag/miniserve-0.35.0) uses tag and title `miniserve-0.35.0`, targets `master`, and carries `miniserve-0.35.0-deps.tar.xz`. Publish each version's bundle and verify its uploaded digest before regenerating the Manifest.

# specular

Specular 1.5.0, an agent-driven TLA+ framework, installs as a read-only tree under `/usr/share/specular` with its harnesses and MCP servers behind USE flags.

## Packaging

[[dev-util/specular/specular-1.5.0-r1.ebuild]] installs the repository-shaped tree Specular expects, since it locates its root from its own source path, and links `/usr/bin/specular` to the tree's launcher.

The tree carries `src`, `scripts`, `skills` and `docs`. Upstream's ablation experiments, its spreadsheet bug recorder and the Copilot harness adapter are dropped. An empty `.specular-packaged` marker tells the patched setup it runs from a package.

Harnesses are USE flags, and each installs its adapter in `scripts/launch/adapters` plus the agent package: `claude-code` and `codex` (both default) and `opencode`. `pi` installs only the adapter, since the pi agent is not packaged. At least one harness is required; a missing adapter makes Specular report an unknown agent.

The other flags:

- `mcp` (default) installs the context-control, TLC, trace-debugger and invariant-checking MCP servers with `dev-python/mcp` and `psutil` from GURU and the main tree.
- `spec-analyzer` also installs the spec-analyzer server and builds its control-flow analyzer.

Upstream's case-studies submodule is not packaged: it archives published reports and models without source checkouts, so it cannot feed pipeline runs.

Specular runs each tool through `tools/<tool>/.venv/bin/python` and treats that path's existence as the tool being installed. The ebuild links each installed tool's path to the system interpreter, which has the dependencies, so no venvs are built.

The control-flow analyzer's CLI parses through SANY in tla2tools, and upstream's ANTLR grammar is unused, so the ebuild compiles only its `CFG` and `printer` packages with `javac` into the jar path the spec analyzer searches. The runtime needs a JDK, because the TLC wrapper resolves the worker count through a Java source-file launch.

## TLA+ tools

`lib/tla2tools.jar` and `lib/CommunityModules-deps.jar` link to jars from two binary packages, which also serve TLA+ use outside Specular.

[[sci-mathematics/tla2tools-bin/tla2tools-bin-1.8.0.ebuild]] installs the TLA+ tools jar of the v1.8.0 tag, revision 40a7882, with `tlc`, `sany`, `pcal` and `tlatex` launchers. Upstream still marks v1.8.0 a prerelease and can replace its asset in place, so the jar is published as an overlay release asset under tag `tla2tools-bin-1.8.0`.

[[sci-mathematics/tla-community-modules-bin/tla-community-modules-bin-202611191749.ebuild]] installs the Community Modules jar with its bundled dependencies from a fixed upstream release. It is newer than the 202505152026 release Specular's setup names; Specular's specs use none of the modules the newer release renamed.

## Local patches

Two patches let Specular run from a read-only, system-owned tree, and a third lets specular-lite run Gentoo's Java.

[[dev-util/specular/files/specular-1.5.0-runs-outside-read-only-tree.patch]] moves run storage out of the tree when the tree is not writable. [[specular:src/specular/storage.py#runs_root]] honors `SPECULAR_RUNS`, then uses `runs/` in a writable checkout, and otherwise `$XDG_STATE_HOME/specular/runs`. The pipeline, the scheduler's agent logs and the stuck-loop watchdog all resolve runs through it.

[[dev-util/specular/files/specular-1.5.0-packaged-setup.patch]] makes `specular setup` configure a packaged tree: it registers harnesses globally, uses the system Python instead of creating venvs, skips building the analyzer and downloading jars, registers only installed MCP servers, configures only harnesses whose adapters are installed, and writes the Codex plugin under `$XDG_DATA_HOME/specular`.

[[dev-util/specular/files/specular-1.5.0-lite-java-launcher.patch]] keeps the Java that specular-lite finds under the name it found, since Gentoo's `/usr/bin/java` links to `run-java-tool`, which dispatches on its invoked name and refuses to run as itself. [[specular:skills/specular-lite/scripts/prepare.py#launcher_path]] makes the path absolute without resolving links.

Tests for the patches run from the source checkout with `unittest` from `tests/unit`, since the guest has no pytest.

## Source checkout

The `specular` external source resolves through `~/dev/mirrors/specular` on this machine.

[[lat.md/lat.md]] pins upstream v1.5.0. The ignored `lat.md/config.local.yaml` selects the local checkout and the patched commit on `elprans/patches-1.5.0`. Follow [[ebuilds#Patch maintenance]] when bumping.

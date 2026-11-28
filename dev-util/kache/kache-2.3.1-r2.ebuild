# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# Registry crates are bundled locally with pycargoebuild from upstream's
# patched Cargo.lock; CRATES lists those the local patches add since.
CRATES="
	libmimalloc-sys@0.1.49
	mimalloc@0.1.52
"

RUST_MIN_VER="1.95.0"

inherit cargo shell-completion

DESCRIPTION="Compiler cache for Rust, C/C++ and CUDA with local and remote stores"
HOMEPAGE="
	https://kunobi.ninja/docs/kache
	https://github.com/kunobi-ninja/kache
"
SRC_URI="
	https://github.com/kunobi-ninja/kache/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
	https://github.com/elprans/gentoo-overlay/releases/download/${P}/${P}-deps.tar.xz
	${CARGO_CRATE_URIS}
"

LICENSE="Apache-2.0"
# Dependent crate licenses
LICENSE+="
	0BSD Apache-2.0 Apache-2.0-with-LLVM-exceptions BSD-2 BSD CC0-1.0
	CDLA-Permissive-2.0 ISC MIT MPL-2.0 Unicode-3.0 Unicode-DFS-2016
	WTFPL-2 ZLIB
"
SLOT="0"
KEYWORDS="~amd64 ~arm64"

QA_FLAGS_IGNORED="
	usr/bin/kache usr/bin/kache-engine
	usr/bin/kache-cl usr/bin/kache-clang-cl
"

PATCHES=(
	# Upstream race: this test does not hold the lock that serializes
	# environment changes, so a parallel test can re-key its probe memo.
	"${FILESDIR}"/${P}-rustdoc-probe-test-env-lock.patch
	# Opt-in [cache] store_compression: compress each fresh output through
	# Btrfs, or APFS decmpfs on macOS, before the store clones it, so the
	# build tree and the store share compressed data. The APFS path needs a
	# decmpfs dependency only the MacPorts port adds.
	"${FILESDIR}"/${P}-store-compression.patch
	# Daemon throughput under parallel builds: mimalloc instead of glibc's
	# per-thread arenas, blocking threads kept for five minutes between
	# bursts, and small key inputs' hashes kept in memory.
	"${FILESDIR}"/${P}-mimalloc.patch
	"${FILESDIR}"/${P}-blocking-thread-keep-alive.patch
	"${FILESDIR}"/${P}-key-input-hash-memo.patch
	# Restore writable outputs by cloning beside the target, instead of
	# through a private directory and a cross-directory rename.
	"${FILESDIR}"/${P}-writable-restore-in-place.patch
	# One prediction row per source tree, so checkouts at different commits
	# stop replacing each other's rows.
	"${FILESDIR}"/${P}-prediction-rows-by-tree.patch
)

# Names linked by upstream's canonical shim farm (kache_shims::farm::SHIM_NAMES).
KACHE_SHIMS=( cc c++ gcc g++ clang clang++ cargo rustdoc )

src_prepare() {
	default
	# Upstream denies every rustc warning, so new lints in a newer compiler
	# would fail the build.
	sed -i '/^\[lints\.rust\]/,/^\[/{/^warnings = "deny"$/d}' Cargo.toml || die
	grep -q '^warnings = "deny"$' Cargo.toml && die "warning denial was not removed"
}

src_test() {
	# Run the unit tests. The integration tests drive real Cargo builds
	# through a background daemon; under Portage's sandbox several fail
	# intermittently on timing, although they pass in a normal environment.
	cargo_src_test --workspace --lib --bins
}

src_install() {
	cargo_src_install

	local kache="${ED}/usr/bin/kache" shell
	for shell in bash fish zsh; do
		"${kache}" completions "${shell}" > "kache.${shell}" || die
	done
	newbashcomp kache.bash kache
	dofishcomp kache.fish
	newzshcomp kache.zsh _kache

	# Compiler-name farm, like ccache's: /usr/lib/kache precedes the real
	# compilers in PATH to route them through kache. The marker tells kache to
	# skip this directory when it looks for the real compiler.
	local name
	for name in "${KACHE_SHIMS[@]}"; do
		dosym -r /usr/bin/kache "/usr/lib/kache/${name}"
	done
	: > "${ED}/usr/lib/kache/.kache-shims" || die
	# Login shells of non-root users put the shims first in PATH. env.d would
	# also reach /etc/profile.env, which Portage builds inherit, so it is not
	# used. The fish file sorts after user conf.d files, keeping the shims
	# ahead of the directories they prepend.
	insinto /etc/profile.d
	newins - kache.sh <<-'_EOF_'
		if [ "$(id -u)" != 0 ]; then
		  case ":${PATH}:" in
		    *:/usr/lib/kache:*) ;;
		    *) PATH="/usr/lib/kache:${PATH}"; export PATH ;;
		  esac
		fi
	_EOF_
	insinto /etc/fish/conf.d
	newins - zz-kache.fish <<-'_EOF_'
		if test (id -u) != 0
		    fish_add_path --global --move --path /usr/lib/kache
		end
	_EOF_

	einstalldocs
}

pkg_postinst() {
	elog "/etc/profile.d/kache.sh and /etc/fish/conf.d/zz-kache.fish put the"
	elog "shim directory ahead of the compilers in non-root login PATHs; log in"
	elog "again to apply it. Portage builds and root shells bypass kache."
	elog "Run 'kache init' as each user to configure Cargo's compiler wrapper"
	elog "and the systemd user service; 'kache init --shims /usr/lib/kache'"
	elog "reuses this package's shim directory, and"
	elog "'kache doctor --probe' checks compile, store and restore locally."
	elog
	elog "Newer clients automatically replace older release daemons on use."
	elog "For same-version rebuilds, finish active builds, then run"
	elog "'kache daemon restart' as the owning user with that cache's config."
	elog
	elog "The store reflinks compiler outputs, so a compressed store directory"
	elog "alone does not compress them. On Btrfs, set in ~/.config/kache/config.toml:"
	elog "  [cache]"
	elog "  store_compression = \"zstd\"   # or zlib, lzo"
	elog "  store_compression_level = 3   # zstd -15..15, zlib 1..9"
	elog "to compress each output before it is stored and shared."
}

# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# Registry crates are bundled locally with pycargoebuild from Cargo.lock.
CRATES="
"

# Edition 2024.
RUST_MIN_VER="1.85.0"

inherit cargo shell-completion systemd

DESCRIPTION="For when you really just want to serve some files over HTTP right now!"
HOMEPAGE="https://github.com/svenstaro/miniserve"
SRC_URI="
	https://github.com/svenstaro/miniserve/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
	https://github.com/elprans/gentoo-overlay/releases/download/${P}/${P}-deps.tar.xz
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+="
	Apache-2.0 BSD-2 BSD CDLA-Permissive-2.0 ISC MIT MPL-2.0 Unicode-3.0
	Unicode-DFS-2016 ZLIB
"
SLOT="0"
KEYWORDS="~amd64 ~arm64"
IUSE="+tls"

QA_FLAGS_IGNORED="usr/bin/miniserve"

PATCHES=(
	# --open: run xdg-open with the served URL once the server is listening.
	"${FILESDIR}"/${P}-open-browser.patch
)

src_configure() {
	local myfeatures=(
		$(usev tls)
	)
	cargo_src_configure --no-default-features
}

src_test() {
	# The integration tests spawn servers on local ports and drive them over
	# HTTP; run the unit tests and the CLI tests that need no network.
	cargo_src_test --bins
}

src_install() {
	cargo_src_install

	local miniserve="${ED}/usr/bin/miniserve" shell
	for shell in bash fish zsh; do
		"${miniserve}" --print-completions "${shell}" > "miniserve.${shell}" || die
	done
	newbashcomp miniserve.bash miniserve
	dofishcomp miniserve.fish
	newzshcomp miniserve.zsh _miniserve

	"${miniserve}" --print-manpage > miniserve.1 || die
	doman miniserve.1

	systemd_dounit packaging/miniserve@.service

	einstalldocs
}

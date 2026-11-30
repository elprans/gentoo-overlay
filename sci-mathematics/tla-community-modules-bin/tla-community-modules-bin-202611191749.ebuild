# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit java-pkg-2

DESCRIPTION="TLA+ Community Modules with their Java overrides and dependencies"
HOMEPAGE="https://github.com/tlaplus/CommunityModules"
SRC_URI="https://github.com/tlaplus/CommunityModules/releases/download/${PV}/CommunityModules-deps.jar -> ${P}-deps.jar"
S="${WORKDIR}"

# The jar bundles Gson and Commons (Apache-2.0), JGraphT (EPL-2.0 or
# LGPL-2.1), JUNGraphT (BSD) and SLF4J (MIT).
LICENSE="MIT Apache-2.0 BSD || ( EPL-2.0 LGPL-2.1 )"
SLOT="0"
KEYWORDS="~amd64 ~arm64"

RDEPEND="
	>=virtual/jre-11:*
	sci-mathematics/tla2tools-bin
"

src_unpack() {
	:
}

src_install() {
	java-pkg_newjar "${DISTDIR}/${P}-deps.jar" CommunityModules-deps.jar
}

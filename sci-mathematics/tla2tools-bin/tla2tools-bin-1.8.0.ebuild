# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit java-pkg-2

DESCRIPTION="TLA+ tools: the TLC model checker, SANY parser, PlusCal translator and TLATeX"
HOMEPAGE="https://lamport.azurewebsites.net/tla/tools.html https://github.com/tlaplus/tlaplus"
# Upstream still marks v1.8.0 a prerelease and can replace its asset in
# place; the overlay release pins the tagged build, revision 40a7882.
SRC_URI="https://github.com/elprans/gentoo-overlay/releases/download/${P}/${P}.jar"
S="${WORKDIR}"

# The jar bundles JLine (BSD), Eclipse LSP4J (EPL-2.0), Gson and Commons
# (Apache-2.0), and JavaMail with JavaBeans Activation (CDDL or GPL-2 with
# the classpath exception).
LICENSE="MIT Apache-2.0 BSD EPL-2.0 || ( CDDL GPL-2-with-classpath-exception )"
SLOT="0"
KEYWORDS="~amd64 ~arm64"

RDEPEND=">=virtual/jre-11:*"

src_unpack() {
	:
}

src_install() {
	java-pkg_newjar "${DISTDIR}/${P}.jar" tla2tools.jar
	java-pkg_dolauncher tlc --main tlc2.TLC
	java-pkg_dolauncher sany --main tla2sany.SANY
	java-pkg_dolauncher pcal --main pcal.trans
	java-pkg_dolauncher tlatex --main tla2tex.TLA
}

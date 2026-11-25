# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{13..14} )
JAVA_PKG_OPT_USE="spec-analyzer"

inherit java-pkg-opt-2 python-single-r1

DESCRIPTION="Agent-driven TLA+ specification, validation and bug finding for real systems"
HOMEPAGE="https://github.com/specular-org/Specular"
SRC_URI="https://github.com/specular-org/Specular/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/Specular-${PV}"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="~amd64 ~arm64"
IUSE="+claude-code +codex +mcp opencode pi spec-analyzer"
REQUIRED_USE="
	${PYTHON_REQUIRED_USE}
	|| ( claude-code codex opencode pi )
	spec-analyzer? ( mcp )
"

# TLC's worker count comes from a Java source-file launch, which needs a JDK.
RDEPEND="
	${PYTHON_DEPS}
	>=virtual/jdk-21:*
	dev-util/github-cli
	dev-vcs/git
	sci-mathematics/tla2tools-bin
	sci-mathematics/tla-community-modules-bin
	claude-code? ( dev-util/claude-code )
	codex? ( dev-util/codex )
	opencode? ( dev-util/opencode-bin )
	mcp? (
		$(python_gen_cond_dep '
			dev-python/mcp[${PYTHON_USEDEP}]
			dev-python/psutil[${PYTHON_USEDEP}]
		')
	)
	spec-analyzer? (
		$(python_gen_cond_dep 'dev-python/jsonschema[${PYTHON_USEDEP}]')
	)
"
DEPEND="spec-analyzer? ( sci-mathematics/tla2tools-bin )"
BDEPEND="spec-analyzer? ( >=virtual/jdk-11:* )"

PATCHES=(
	"${FILESDIR}"/${P}-runs-outside-read-only-tree.patch
	"${FILESDIR}"/${P}-packaged-setup.patch
	"${FILESDIR}"/${P}-lite-java-launcher.patch
)

pkg_setup() {
	python-single-r1_pkg_setup
	java-pkg-opt-2_pkg_setup
}

src_prepare() {
	default
	java-pkg-opt-2_src_prepare

	# Upstream's experiment scaffolding and bug recorder, and the Copilot harness.
	rm -r scripts/exp/ablation tools/*/tests || die
	rm scripts/infra/record_bug.py scripts/launch/adapters/copilot-cli.sh || die
	# setup.sh skips the harnesses whose adapters are absent.
	local harness
	for harness in claude-code codex opencode pi; do
		use ${harness} || rm "scripts/launch/adapters/${harness}.sh" || die
	done
	sed -i "s:^exec python3 :exec ${EPYTHON} :" specular || die
}

src_compile() {
	use spec-analyzer || return
	# The CFA CLI parses through SANY; upstream's ANTLR grammar is unused.
	local cfa=tools/cfa
	mkdir -p "${cfa}"/classes "${cfa}"/target || die
	ejavac -d "${cfa}"/classes -cp "$(java-pkg_getjars tla2tools-bin)" \
		"${cfa}"/src/main/java/{CFG,printer}/*.java
	printf 'Main-Class: CFG.SANYTransformerCli\n' > "${T}"/MANIFEST.MF || die
	"$(java-config -j)" cfm "${cfa}"/target/tlaplus-parser-1.0-SNAPSHOT.jar \
		"${T}"/MANIFEST.MF -C "${cfa}"/classes . || die
}

src_install() {
	local root=/usr/share/${PN} tool
	local -a tools=()
	use mcp && tools+=( context_control tlc_tools trace_debugger inv_checking_tool )
	use spec-analyzer && tools+=( spec_analyzer )

	insinto "${root}"
	doins -r docs scripts skills src specular
	for tool in "${tools[@]}"; do
		insinto "${root}"/tools
		doins -r tools/${tool}
		# Specular runs each tool through its venv's interpreter; the system
		# one has the dependencies.
		dosym -r "${PYTHON}" "${root}"/tools/${tool}/.venv/bin/python
	done
	if use spec-analyzer; then
		insinto "${root}"/tools/cfa/target
		doins tools/cfa/target/tlaplus-parser-1.0-SNAPSHOT.jar
	fi

	# doins drops modes: restore the executables'.
	local file
	while IFS= read -r -d '' file; do
		[[ -e ${ED}${root}/${file#./} ]] && fperms 0755 "${root}/${file#./}"
	done < <(find . -type f -perm -u+x -print0 || die)

	dosym -r /usr/share/tla2tools-bin/lib/tla2tools.jar "${root}"/lib/tla2tools.jar
	dosym -r /usr/share/tla-community-modules-bin/lib/CommunityModules-deps.jar \
		"${root}"/lib/CommunityModules-deps.jar
	# Marks the tree read-only: setup configures harnesses globally and runs
	# go under XDG_STATE_HOME.
	touch "${ED}${root}"/.specular-packaged || die
	dosym -r "${root}"/specular /usr/bin/specular

	python_optimize "${ED}${root}"/src
	use mcp && python_optimize "${ED}${root}"/tools
	dodoc README.md CHANGELOG.md
}

pkg_postinst() {
	elog "Run 'specular setup' as your user to register Specular's skills and"
	elog "MCP servers with the installed harnesses."
	if use pi; then
		elog "The pi harness is not packaged; install the pi agent separately."
	fi
}

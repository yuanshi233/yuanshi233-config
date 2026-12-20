#!/bin/sh
set -eu

repo_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
trap 'exit 1' HUP INT TERM

fail() {
	printf 'install test failed: %s\n' "$*" >&2
	exit 1
}

installer="$root/config repo/scripts/install.sh"
mkdir -p "$(dirname -- "$installer")"
cp "$repo_dir/scripts/install.sh" "$installer"
for source in bootstrap.md identity.md engineering-contract.md engineering-workflow.md; do
	cp "$repo_dir/$source" "$root/config repo/$source"
done
HOME="$root/home"
export HOME
unset CODEX_HOME CLAUDE_CONFIG_DIR
mkdir "$HOME"
codex="$HOME/.codex/AGENTS.md"
claude="$HOME/.claude/CLAUDE.md"
install() { sh "$installer" "$@"; }
reject() {
	if install "$@" >"$root/rejection" 2>&1; then
		fail "expected rejection: $*"
	fi
}

reject --check
mv "$root/config repo/engineering-workflow.md" "$root/workflow"
reject
grep -Fq 'missing or unreadable source' "$root/rejection" || fail 'missing-source diagnostic'
[ ! -d "$HOME/.codex" ] && [ ! -d "$HOME/.claude" ] || fail 'failed installation wrote config'
mv "$root/workflow" "$root/config repo/engineering-workflow.md"
install
install --check
cmp "$codex" "$claude"
grep -Fq '始终使用中文' "$codex" || fail 'bootstrap missing'
for source in identity.md engineering-contract.md engineering-workflow.md; do
	grep -Fq "/config repo/$source" "$codex" || fail "source missing: $source"
done
[ ! -e "$HOME/AGENTS.md" ] || fail 'wrote unrelated home AGENTS.md'
[ ! -d "$root/config repo/.local-backups" ] || fail 'backed up a fresh install'

# Any modification within the managed block is drift even if all markers remain.
cp "$codex" "$root/expected"
{
	printf 'Local introduction\r\n\r\n'
	printf '<!-- yuanshi233-managed:start -->\r\nStale payload\r\n<!-- yuanshi233-managed:end -->\r\n'
	printf '\r\nLocal footer\r\n'
} >"$codex"
cp "$codex" "$root/original"
reject --check
cmp "$codex" "$root/original"
install
{
	printf 'Local introduction\r\n\r\n'
	cat "$root/expected"
	printf '\r\nLocal footer\r\n'
} >"$root/merged"
cmp "$codex" "$root/merged"
set -- "$root/config repo/.local-backups/"*/.codex/AGENTS.md
[ "$#" = 1 ] || fail 'expected one backup'
cmp "$1" "$root/original"
install --check
install
set -- "$root/config repo/.local-backups/"*/.codex/AGENTS.md
[ "$#" = 1 ] || fail 'idempotent install created a backup'

# A malformed, ambiguous or shadowed entry must not mutate the other target.
printf 'Claude local notes\n' >"$claude"
cp "$claude" "$root/claude-local"
for invalid in missing-end duplicate legacy; do
	case $invalid in
		missing-end) printf '<!-- yuanshi233-managed:start -->\n' >"$codex" ;;
		duplicate) cat "$root/expected" "$root/expected" >"$codex" ;;
		legacy) printf '<!-- yuanshi233-bootstrap:start -->\n' >"$codex" ;;
	esac
	cp "$codex" "$root/invalid"
	reject
	cmp "$claude" "$root/claude-local"
	cmp "$codex" "$root/invalid"
done
cp "$root/expected" "$codex"
printf 'Local override\n' >"$HOME/.codex/AGENTS.override.md"
reject
reject --check
cmp "$claude" "$root/claude-local"

# Custom config roots, including spaces and native Windows paths.
CODEX_HOME="$root/custom Codex"
CLAUDE_CONFIG_DIR="$root/custom Claude"
mkdir "$CODEX_HOME" "$CLAUDE_CONFIG_DIR"
printf 'Local Codex notes\n' >"$CODEX_HOME/AGENTS.md"
: >"$CLAUDE_CONFIG_DIR/CLAUDE.md"
case $(uname -s) in
	MINGW* | MSYS*)
		CODEX_HOME=$(cygpath -aw "$CODEX_HOME")
		CLAUDE_CONFIG_DIR=$(cygpath -aw "$CLAUDE_CONFIG_DIR") ;;
esac
export CODEX_HOME CLAUDE_CONFIG_DIR
install
install --check
{
	printf 'Local Codex notes\n\n'
	cat "$root/expected"
} >"$root/expected-custom"
cmp "$root/expected-custom" "$root/custom Codex/AGENTS.md"
cmp "$root/expected" "$root/custom Claude/CLAUDE.md"

printf 'Claude Code and Codex installer tests passed.\n'

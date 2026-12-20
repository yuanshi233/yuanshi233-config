#!/bin/sh
set -eu
umask 077

case $#:${1:-} in
	0:) mode=install ;;
	1:--check) mode=check ;;
	*) printf 'usage: %s [--check]\n' "$0" >&2; exit 2 ;;
esac

fail() {
	printf 'install: %s\n' "$*" >&2
	exit 1
}

repo_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
for source in bootstrap.md identity.md engineering-contract.md engineering-workflow.md; do
	[ -s "$repo_dir/$source" ] && [ -r "$repo_dir/$source" ] || fail "missing or unreadable source: $source"
done
start='<!-- yuanshi233-managed:start -->'
end='<!-- yuanshi233-managed:end -->'

case $(uname -s) in
	MINGW* | MSYS*)
		codex_dir=$(cygpath -au "${CODEX_HOME:-$HOME/.codex}")
		claude_dir=$(cygpath -au "${CLAUDE_CONFIG_DIR:-$HOME/.claude}")
		source_dir=$(cygpath -am "$repo_dir")
		;;
	*)
		codex_dir=${CODEX_HOME:-$HOME/.codex}
		claude_dir=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
		source_dir=$repo_dir
		;;
esac

codex_target=$codex_dir/AGENTS.md
claude_target=$claude_dir/CLAUDE.md
# Codex uses only the first nonempty global instruction file. Do not report a
# successful installation when a local override would shadow it.
if [ -s "$codex_dir/AGENTS.override.md" ]; then
	fail "$codex_dir/AGENTS.override.md may shadow $codex_target; resolve the override first"
fi

work=$(mktemp -d)
codex_tmp=
claude_tmp=
cleanup() {
	[ -z "$codex_tmp" ] || rm -f -- "$codex_tmp"
	[ -z "$claude_tmp" ] || rm -f -- "$claude_tmp"
	rm -rf -- "$work"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

{
	printf '%s\n\n' "$start"
	cat "$repo_dir/bootstrap.md"
	printf '\n## 按需查阅（这里的路径不是自动导入）\n\n'
	printf -- '- 协作风格、连续性和来源：`%s/identity.md`\n' "$source_dir"
	printf -- '- 兼容性、工作区保护、验证或授权边界：`%s/engineering-contract.md`\n' "$source_dir"
	printf -- '- 跨模块、复杂排查、高风险实施或交接：`%s/engineering-workflow.md`\n' "$source_dir"
	printf '\n%s\n' "$end"
} >"$work/managed"

prepare() {
	target=$1
	rendered=$2
	if [ -L "$target" ] || { [ -e "$target" ] && [ ! -f "$target" ]; }; then
		fail "not a regular instruction file: $target"
	fi
	if [ ! -f "$target" ]; then
		cp "$work/managed" "$rendered"
		return
	fi

	# The old installer owned the whole file, including text after its markers.
	# It cannot be removed mechanically without risking local edits.
	if grep -Fq 'yuanshi233-bootstrap:start' "$target"; then
		fail "legacy entry requires manual migration: $target (see README)"
	fi

	# Replace exactly one complete, line-delimited managed block. Preserve
	# every other text line, including blank lines and user instructions.
	# BINMODE keeps CR bytes outside the managed block on Git for Windows.
	if ! awk -v BINMODE=3 -v begin="$start" -v end="$end" '
		FNR == NR { block = block $0 "\n"; next }
		{
			has_content = 1
			line = $0
			sub(/\r$/, "", line)
			if (FNR == 1) sub(/^\357\273\277/, "", line)
			if (line == begin) {
				if (seen++) { bad = 1; exit 1 }
				if (FNR == 1 && $0 ~ /^\357\273\277/) printf "\357\273\277"
				printf "%s", block
				inside = 1
			} else if (line == end) {
				if (!inside) { bad = 1; exit 1 }
				inside = 0
			} else if (!inside) {
				print
			}
		}
		END {
			if (bad || inside) exit 1
			if (!seen) {
				if (has_content) print ""
				printf "%s", block
			}
		}
	' "$work/managed" "$target" >"$rendered"; then
		fail "malformed or duplicate managed markers: $target"
	fi
}

prepare "$codex_target" "$work/codex"
prepare "$claude_target" "$work/claude"

codex_changed=0
claude_changed=0
cmp -s "$work/codex" "$codex_target" || codex_changed=1
cmp -s "$work/claude" "$claude_target" || claude_changed=1

if [ "$codex_changed$claude_changed" = 00 ]; then
	printf 'Claude Code and Codex instructions are current.\n'
	exit 0
fi
if [ "$mode" = check ]; then
	[ "$codex_changed" = 0 ] || printf 'stale or missing: %s\n' "$codex_target" >&2
	[ "$claude_changed" = 0 ] || printf 'stale or missing: %s\n' "$claude_target" >&2
	exit 1
fi

# Stage both outputs on their target filesystems before replacing either file.
if [ "$codex_changed" = 1 ]; then
	mkdir -p -- "$codex_dir"
	codex_tmp=$(mktemp "$codex_target.tmp.XXXXXX")
	cp "$work/codex" "$codex_tmp"
fi
if [ "$claude_changed" = 1 ]; then
	mkdir -p -- "$claude_dir"
	claude_tmp=$(mktemp "$claude_target.tmp.XXXXXX")
	cp "$work/claude" "$claude_tmp"
fi

if { [ "$codex_changed" = 1 ] && [ -f "$codex_target" ]; } ||
   { [ "$claude_changed" = 1 ] && [ -f "$claude_target" ]; }; then
	mkdir -p "$repo_dir/.local-backups"
	backup=$(mktemp -d "$repo_dir/.local-backups/$(date '+%Y%m%d-%H%M%S').XXXXXX")
	if [ "$codex_changed" = 1 ] && [ -f "$codex_target" ]; then
		mkdir "$backup/.codex"
		cp -p -- "$codex_target" "$backup/.codex/AGENTS.md"
	fi
	if [ "$claude_changed" = 1 ] && [ -f "$claude_target" ]; then
		mkdir "$backup/.claude"
		cp -p -- "$claude_target" "$backup/.claude/CLAUDE.md"
	fi
	printf 'Backups: %s\n' "$backup"
fi

[ "$codex_changed" = 0 ] || mv -f -- "$codex_tmp" "$codex_target"
[ "$claude_changed" = 0 ] || mv -f -- "$claude_tmp" "$claude_target"
printf 'Installed Claude Code and Codex instructions. Start new sessions to load them.\n'

#!/usr/bin/env bash
# unvault.sh [--print]: skills/uninstall § 2 (D53). The vault this repo's local
# configuration points at (AGENTS.local.md, or the switch's stash when the vault is
# switched off): --print shows its path and its size, nothing else; without it the folder
# is deleted. Run it BEFORE unconfigure.sh, which removes the line that names the vault.
# The caller confirms with the user first: a vault is the maintainer's notes, outside git,
# with no backup. Only a folder straight under ~/Cognisphere/Projects/ is ever deleted,
# never a link, never ~/Cognisphere/Shared. Several repos may share one vault: say so.
# Exit 0 done, 1 not a git repo or no such folder, 3 no vault named here, 4 the path
# is not one this script may delete (left alone).
here="$(cd "$(dirname "$0")" && pwd)"; plugin="$(dirname "$here")"
. "$here/../io.github.rockberpro-labs.cognisphere/hooks/vault-of.sh"
top="$(git rev-parse --show-toplevel)" || exit 1
stash="$(git rev-parse --git-path cognisphere/agent-workspace.md)"
v="$(vault_named "$top")"
if [ -z "$v" ] && [ -f "$stash" ]; then
  v="$(sed -n 's/^- The vault for this project is `\([^`]*\)`.*/\1/p' "$stash" | head -n 1)"
fi
[ -n "$v" ] || { echo "no vault named in $top/AGENTS.local.md" >&2; exit 3; }
case "$v" in '~/'*) v="$HOME/${v#'~/'}" ;; esac
v="${v%/}"
case "$v" in
  "$HOME/Cognisphere/Projects/"*) ;;
  *) echo "not under $HOME/Cognisphere/Projects/: $v (left alone)" >&2; exit 4 ;;
esac
case "${v#"$HOME/Cognisphere/Projects/"}" in
  */*|''|.|..) echo "not a project folder: $v (left alone)" >&2; exit 4 ;;
esac
[ -L "$v" ] && { echo "a link, not a folder: $v (left alone)" >&2; exit 4; }
[ -d "$v" ] || { echo "no such folder: $v" >&2; exit 1; }
if [ "${1:-}" = --print ]; then
  printf 'vault=%s\nsize=%s\nfiles=%s\n' "$v" "$(du -sh "$v" | cut -f1)" "$(find "$v" -type f | wc -l | tr -d ' ')"
  exit 0
fi
rm -rf -- "$v" && echo "removed $v"

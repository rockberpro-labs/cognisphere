#!/usr/bin/env bash
# vault-switch.sh off|on|status: the reversible switch of skills/vault (D53).
# The vault's hooks act only when AGENTS.local.md carries the line "The vault for this
# project is `…`" (hooks/vault-of.sh), which sits in § Agent workspace. off moves that
# whole section into a stash inside .git/ (untracked, per worktree like AGENTS.local.md)
# and leaves a one-line placeholder, so every hook goes quiet at once and the agent stops
# reading the vault instructions. on puts the section back, byte for byte. The vault, the
# local settings and the other sections are never touched.
# One line per change. status prints on, off or none. Idempotent.
# Exit 0 done (or already so), 1 not a git repo, 3 no vault configured here (no
# AGENTS.local.md with § Agent workspace: run /cognisphere:vault; in an own-repo
# sub-project, run it at the root), 4 off, but the stash is gone (the skill removes the
# placeholder and reruns configure.sh).
cd "$(git rev-parse --show-toplevel)" || exit 1
f=AGENTS.local.md
stash="$(git rev-parse --git-path cognisphere/agent-workspace.md)"
export CS_PH='- Switched off: `/cognisphere:vault --on` restores it.' CS_STASH="$stash"

state() {
  if [ ! -f "$f" ]; then echo none
  elif perl -0777 -ne 'exit(!/^## Agent workspace\n\n\Q$ENV{CS_PH}\E/m)' "$f"; then echo off
  elif grep -qx '## Agent workspace' "$f"; then echo on
  else echo none; fi
}

case "${1:-}" in
  status) state ;;
  off)
    case "$(state)" in
      off) echo "already off"; exit 0 ;;
      none) echo "no vault configured in $PWD/$f" >&2; exit 3 ;;
    esac
    mkdir -p "$(dirname "$stash")" || exit 1
    perl -0777 -i -pe '
      s/^(## Agent workspace\n.*?)(?=\n## |\z)/
        open(my $o, ">:raw", $ENV{CS_STASH}) or die "$ENV{CS_STASH}: $!\n"; print $o $1; close $o;
        "## Agent workspace\n\n$ENV{CS_PH}" . ($1 =~ m{\n\z} ? "\n" : "")/mse' "$f" || exit 1
    echo "off     $f: ## Agent workspace -> $stash" ;;
  on)
    case "$(state)" in
      on) echo "already on"; exit 0 ;;
      none) echo "no vault configured in $PWD/$f" >&2; exit 3 ;;
    esac
    [ -f "$stash" ] || { echo "no stash at $stash: remove the placeholder section and rerun configure.sh" >&2; exit 4; }
    perl -0777 -i -pe '
      BEGIN { open(my $h, "<:raw", $ENV{CS_STASH}) or die "$ENV{CS_STASH}: $!\n"; local $/; $s = <$h> }
      s/^## Agent workspace\n\n\Q$ENV{CS_PH}\E(?:\n(?=\n## |\z)|(?=\n## )|\z)/$s/ms' "$f" || exit 1
    rm -f "$stash"; echo "on      $f: ## Agent workspace restored" ;;
  *) echo "usage: vault-switch.sh off|on|status" >&2; exit 1 ;;
esac

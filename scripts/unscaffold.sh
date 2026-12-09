#!/usr/bin/env bash
# unscaffold.sh [--project <dir>] [--content]: skills/uninstall § 3 (D53), the reverse of
# scaffold.sh and guards.sh. Removes the versioned harness: a change git tracks, for the
# whole team. Never stages or commits. One line per change ("removed", "kept").
#   always   the guard copy (.agents/hooks/guard.sh, and the older guard copies) and its
#            registration in .agents/settings.json; the entries of templates/settings.json;
#            .agents/rules/memory.md (cognisphere's rule); the AGENTS.local.md and
#            CLAUDE.local.md lines in .gitignore, once those files are gone; a same-repo
#            sub-project's commit.md link; .agents/.gitignore when nothing needs it; then
#            .agents/ itself and the .claude link to it when they are empty.
#   --content  also the project's own content: .agents/memory/ (the notes), the rest of
#            .agents/rules/ and § Memory Catalog of AGENTS.md. Opt-in: that is the team's work.
# AGENTS.md, CLAUDE.md (a link to it) and everything else in .agents/ stay: they are the
# project's. Run unconfigure.sh first, so the local files are gone.
# Exit 0 done, 2 settings.json is not valid JSON (left untouched), 1 not a git repo or no
# such sub-project folder.
here="$(cd "$(dirname "$0")" && pwd)"; plugin="$(dirname "$here")"
sub=; content=
while [ $# -gt 0 ]; do
  case "$1" in
    --project) sub="${2:?usage: unscaffold.sh [--project <dir>] [--content]}"; shift 2 ;;
    --content) content=1; shift ;;
    *) echo "unknown flag: $1" >&2; exit 1 ;;
  esac
done
. "$here/target.sh"; target "$sub" || exit 1
cd "$dir" || exit 1
rc=0; keep() { [ "$1" -gt "$rc" ] && rc="$1"; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
settings=.agents/settings.json

# 1. The guards: the registration first (what guards.sh --check reports), then the copies.
bash "$here/guards.sh" ${sub:+--project "$sub"} --check | sed -n 's/^registered //p' | while IFS= read -r cmd; do
  perl -MJSON::PP -e 'print JSON::PP->new->pretty->encode({ hooks => { PreToolUse => [
    { matcher => "Bash", hooks => [ { type => "command", command => $ARGV[0] } ] } ] } })' "$cmd" > "$tmp/guard.json"
  perl "$here/merge-json.pl" --remove "$settings" "$tmp/guard.json"
done
keep $?
if bash "$here/guards.sh" ${sub:+--project "$sub"} --check | grep -q '^registered '; then
  echo "kept    $settings: a guard registration that differs from the one guards.sh writes (remove it by hand)"
fi
for g in guard master-guard secret-guard memory-drift-guard; do
  [ -e ".agents/hooks/$g.sh" ] && { rm -f ".agents/hooks/$g.sh"; echo "removed .agents/hooks/$g.sh"; }
done
rmdir .agents/hooks 2>/dev/null

# 2. The entries scaffold.sh merged into settings.json.
perl "$here/merge-json.pl" --remove "$settings" "$plugin/templates/settings.json"; keep $?

# 3. The anti-drift rule, while it is cognisphere's.
if grep -qF '/cognisphere:update' .agents/rules/memory.md 2>/dev/null; then
  rm -f .agents/rules/memory.md; echo "removed .agents/rules/memory.md"
fi
if [ -L .agents/rules/commit.md ] && [ "$layout" = same-repo ]; then
  rm .agents/rules/commit.md; echo "removed .agents/rules/commit.md (the link to the root's)"
fi

# 4. The project's own content, only when asked.
if [ -n "$content" ]; then
  [ -d .agents/memory ] && { rm -rf .agents/memory; echo "removed .agents/memory/"; }
  [ -d .agents/rules ] && { rm -rf .agents/rules; echo "removed .agents/rules/"; }
  if grep -qx '## Memory Catalog' AGENTS.md 2>/dev/null; then
    perl -0pi -e 's/\n*## Memory Catalog\n.*?(?=\n## |\z)//s; s/\n*\z/\n/' AGENTS.md
    echo "removed AGENTS.md: ## Memory Catalog"
  fi
fi
rmdir .agents/rules 2>/dev/null; rmdir .agents/memory 2>/dev/null

# 5. .gitignore: the local files' lines, once the files are gone.
for f in AGENTS.local.md CLAUDE.local.md; do
  if [ -e "$f" ] || [ -L "$f" ]; then
    grep -qsxF "$f" .gitignore && echo "kept    .gitignore: $f (the file is still here)"
  elif grep -qsxF "$f" .gitignore; then
    grep -vxF "$f" .gitignore > "$tmp/gitignore"; cat "$tmp/gitignore" > .gitignore; echo "removed .gitignore: $f"
  fi
done

# 6. .agents/ and its link, when nothing of the project's is left in them.
if [ -f .agents/.gitignore ] && [ ! -e .agents/settings.local.json ] \
   && [ -z "$(grep -vxF -e settings.local.json -e .obsidian .agents/.gitignore)" ]; then
  rm .agents/.gitignore; echo "removed .agents/.gitignore"
fi
if rmdir .agents 2>/dev/null; then
  echo "removed .agents/"
  [ -L .claude ] && [ "$(readlink .claude)" = .agents ] && { rm .claude; echo "removed .claude (the link)"; }
elif [ -d .agents ]; then
  echo "kept    .agents/: it still holds $(ls -A .agents | tr '\n' ' ')"
fi
exit "$rc"

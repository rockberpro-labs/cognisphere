#!/usr/bin/env bash
# unconfigure.sh [--project <dir>]: skills/uninstall § 1 (D53), the reverse of configure.sh.
# Removes the unversioned link between this repo and its vault. The vault itself stays
# (unvault.sh). Creates nothing; one line per change ("removed", "kept", "deleted").
#   AGENTS.local.md   drops § Agent workspace (also its switched-off placeholder) and
#                     § Repo layer; § Working style only while it is still one of
#                     templates/styles/*.md word for word (an edited one is the
#                     maintainer's: kept). Nothing left but the title: the file is
#                     deleted, and CLAUDE.local.md with it when it links to it.
#   settings.local.json  takes out the entries of templates/settings.local.json (the
#                     vault's permissions) and keeps any other; left empty: deleted.
#   .git/info/exclude the lines for files that are gone (repo-layer.sh).
#   the switch's stash in .git/ (vault-switch.sh).
# --project: a sub-project (D38). Same-repo: the root's files apply, nothing to remove.
# Own-repo: only its settings.local.json.
# Exit 0 done, 2 settings.local.json is not valid JSON (left untouched), 1 not a git repo
# or no such sub-project folder.
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/../io.github.rockberpro-labs.cognisphere/hooks/vault-of.sh"
if [ "${1:-}" = --project ]; then
  . "$here/names.sh" --project "${2:?usage: unconfigure.sh [--project <dir>]}" || exit 1
else
  . "$here/names.sh" || exit 1
fi
if [ "$layout" = same-repo ]; then echo "covered $tag/: same repo as the root, whose local files apply"; exit 0; fi

# The vault's name is whatever the root's configuration says, not always the folder's.
stash="$(git -C "$top" rev-parse --git-path cognisphere/agent-workspace.md)"
named="$(vault_named "$top")"
[ -z "$named" ] && [ -f "$stash" ] && \
  named="$(sed -n 's/^- The vault for this project is `\([^`]*\)`.*/\1/p' "$stash" | head -n 1)"
if [ -n "$named" ]; then named="${named%/}"; export CS_PROJECT="${named##*/}"; fi

cd "$dir" || exit 1
rc=0; keep() { [ "$1" -gt "$rc" ] && rc="$1"; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT

if [ "$layout" = root ]; then
  if [ -f AGENTS.local.md ]; then
    perl -e '
      my ($file, @styles) = @ARGV;
      open my $h, "<:raw", $file or die "$file: $!\n"; my $text = do { local $/; <$h> }; close $h;
      my $norm = sub { my $t = shift; $t =~ s/^\s+|\s+$//g; $t };
      my @own = map { open my $s, "<:raw", $_ or die "$_: $!\n"; $norm->(do { local $/; <$s> }) } @styles;
      my ($pre, @sec) = split /^(?=## )/m, $text;
      unshift @sec, $pre if defined $pre && $pre =~ /^## /;
      $pre = "" if @sec && $sec[0] eq $pre;
      my @keep;
      for my $s (@sec) {
        my ($head, $body) = split /\n/, $s, 2; $body //= "";
        if ($head eq "## Agent workspace" || $head eq "## Repo layer") { print "removed $file: $head\n"; next }
        if ($head eq "## Working style") {
          if (grep { $_ eq $norm->($body) } @own) { print "removed $file: $head\n"; next }
          print "kept    $file: $head (edited: the maintainer'"'"'s)\n";
        }
        push @keep, $s;
      }
      exit 0 unless @sec;
      if (!@keep && ($pre // "") =~ /\A\s*(?:#[^\n]*)?\s*\z/) { unlink $file or die "$file: $!\n"; print "deleted $file\n"; exit 0 }
      my $out = join "", ($pre // ""), @keep; $out =~ s/\n*\z/\n/;
      my $was = $text; $was =~ s/\n*\z/\n/;
      exit 0 if $out eq $was;
      open my $o, ">:raw", "$file.new" or die "$file.new: $!\n"; print $o $out; close $o or die;
      rename "$file.new", $file or die "$file: $!\n";' AGENTS.local.md "$plugin"/templates/styles/*.md || keep 1
  fi
  if [ -L CLAUDE.local.md ] && [ "$(readlink CLAUDE.local.md)" = AGENTS.local.md ] && [ ! -e AGENTS.local.md ]; then
    rm CLAUDE.local.md; echo "deleted CLAUDE.local.md"
  fi
  if [ -f "$stash" ]; then rm -f "$stash"; rmdir "$(dirname "$stash")" 2>/dev/null; echo "deleted $stash"; fi
fi

# The vault's permissions, wherever the repo layer put them (.agents/, or .claude/ when
# it is a real folder: a link leads to the same file, which a rerun finds already gone).
if [ -n "${CS_PROJECT:-}" ]; then
  fill "$plugin/templates/settings.local.json" > "$tmp/settings.json"
  for s in .agents/settings.local.json .claude/settings.local.json; do
    [ -e "$s" ] && { perl "$here/merge-json.pl" --remove "$s" "$tmp/settings.json"; keep $?; }
  done
  [ -d .claude ] && [ ! -L .claude ] && rmdir .claude 2>/dev/null && echo "deleted .claude (empty)"
else
  [ -e .agents/settings.local.json ] || [ -e .claude/settings.local.json ] \
    && echo "kept    settings.local.json: no vault named, so its entries can't be told apart"
fi

bash "$here/repo-layer.sh"
exit "$rc"

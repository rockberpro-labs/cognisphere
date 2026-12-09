---
name: uninstall
description: Removes cognisphere from a repo, in layers - always the local link to the vault (the vault section of AGENTS.local.md, the vault's entries in settings.local.json, the local .git/info/exclude lines), so the vault's hooks stop writing; optionally the vault folder in ~/Cognisphere/Projects/ (--vault) and the versioned harness (--harness, with --content for the project's own memory notes and rules). Use when the user asks to uninstall, remove, drop or get rid of cognisphere or the vault from a project. To only pause the vault and bring it back later, use /cognisphere:vault --off and --on instead. With --project <dir>, a sub-project. Shows what it will remove and asks before deleting anything.
argument-hint: "[--vault] [--harness [--content]] [--project <dir>]"
disable-model-invocation: true
---

# uninstall

`<plugin>` in the procedures is `${PLUGIN_ROOT} (Claude Code: ${CLAUDE_PLUGIN_ROOT})`.

The reverse of `/cognisphere:install`, in layers, each one a flag. **Nothing is removed
that the user hasn't seen listed first**, and nothing is ever staged or committed: what
is tracked by git (`--harness`) shows up in `git status` for the user to review. To
pause instead of remove, `/cognisphere:vault --off` keeps everything and `--on` brings
it back (D53).

| Layer | Flag | Removes | Reversible |
|---|---|---|---|
| Local link | always | the vault section of `AGENTS.local.md`, the vault's entries in `settings.local.json`, the `.git/info/exclude` lines, the switch's stash. The vault's hooks stop at once. | `/cognisphere:vault` (the vault is untouched) |
| Vault | `--vault` | `~/Cognisphere/Projects/<project>/`, notes included | No: outside git, no backup |
| Harness | `--harness` | the guard and its registration, the settings entries, the anti-drift rule, the `.gitignore` lines, `.agents/` once empty | By `git checkout` |
| Content | `--harness --content` | also `.agents/memory/`, the rest of `.agents/rules/` and `AGENTS.md` § Memory Catalog | By `git checkout` |

The plugin's own hooks stay installed in the client (they act only where a vault is
named): removing the plugin itself is the client's plugin manager (`GUIDE.md § Uninstall`).

## 0. Preflight

```bash
cd "$(git rev-parse --show-toplevel)" || exit 1   # not a git repo → stop and say so
```

Scripts in `${PLUGIN_ROOT}/scripts/`, run as written, never retyped. Survey without
writing:

- `scripts/names.sh` (repo layer, project), `scripts/unvault.sh --print` (the vault, its
  size and file count; exit 3 → no vault is named here, so the vault layers have
  nothing to remove).
- `git status --porcelain` (kept for § 4), and `git ls-files` for what `--harness` would
  touch: which of those files git tracks.
- The vault named is `~/Cognisphere/Projects/<project>/` and more than one repo or
  worktree may name it: say so before offering `--vault`.

Then ask **one round of questions, before writing anything**, in the user's language,
for what the arguments didn't already answer:

- **What to remove** — the layers above, each with what it would delete here (the real
  files and counts, not the table). The local link is always on.
- **`--vault`** — name the folder, its size and file count, and say it can't be undone.
  Ask for an explicit yes; the vault's `Human/` notes are the user's own writing.
- **`--harness`** — it changes files the whole team has. Say which are tracked and that
  the user commits (or discards) the result. **`--content`** deletes the notes and rules
  the team wrote: ask separately, default no.

**`--project <dir>`** → a sub-project (D38): `bash scripts/target.sh <dir>` first (a
message → stop and say it). The vault is the root's, so `--vault` is refused: run it at
the root. Pass `--project <dir>` to the scripts below.

## 1. Vault — only with `--vault`, and before step 2

`scripts/unvault.sh`. It runs **first**: it reads the vault's path from the line step 2
removes. It refuses a path outside `~/Cognisphere/Projects/<name>` and a link (exit 4:
report it, delete nothing). `~/Cognisphere/Shared/` and the root README are never touched.

## 2. Local link — always

`scripts/unconfigure.sh [--project <dir>]`. Exit 2 → `settings.local.json` is not valid
JSON: left untouched, say so. A kept `## Working style` was edited by the user: it
stays, with the file.

## 3. Harness — only with `--harness`

`scripts/unscaffold.sh [--project <dir>] [--content]`. Run after step 2, so the local
files are gone and their `.gitignore` lines can go. `AGENTS.md` and the `CLAUDE.md` link
stay: they are the project's. Exit 2 → `settings.json` is not valid JSON: left
untouched.

## 4. Report

- **Repo:** compare `git status --porcelain` with the survey's. Only the lines step 3
  explains may be new; anything else is a defect of this run, reported as such. Never
  stage or commit; say that `git checkout -- <path>` undoes `--harness`.
- **Removed vs. kept**, one list: each script line, and what stayed and why (an edited
  working style, other keys in `settings.local.json`, the project's own `.agents/`
  files, `AGENTS.md`).
- **Vault:** deleted, or "kept at `<path>`": `/cognisphere:vault` points a repo at it
  again.
- **Restart the session** so `CLAUDE.local.md` and the settings stop loading.
- The plugin's hooks run in other repos that still name a vault; to remove the plugin
  itself, use the client's plugin manager.

# How I Sync Jon Murphy's Upstream Into My Repo

I set this up so I never have to clone Jon's repo separately again.
Three remotes, one working directory, zero confusion — hopefully.

| Remote | Where it points | Can I push? | What it's for |
|--------|----------------|:-----------:|---------------|
| `origin` | `codeberg.org/H-ipfire/rpz-ipfire` | YES | My repo. Everything goes here. |
| `github` | `github.com/horace-michael/rpz-ipfire` | YES | Clean release mirror. Touch only when releasing. |
| `upstream` | `github.com/JonMurphy/RPZ_add-on` | **NO** | Jon's source. I fetch from here, never push. |

The rule is simple: `git push` means `git push origin`. Always.
The `upstream` remote is a read-only window. I look through it, I don't climb through it.

---

## Step 1 — Did Jon release anything new?

```bash
cd ~/Codeberg/H-ipfire/rpz-ipfire

git fetch upstream

git log upstream/main --oneline | head -20
```

If the log looks boring and nothing jumps out — I'm done. Move on.

---

## Step 2 — OK something changed. What exactly?

```bash
# Look at a specific file I care about
git diff upstream/main -- config/rpz/rpz-make

# Or scan the whole config tree
git diff upstream/main -- config/rpz/
git diff upstream/main -- html/cgi-bin/
```

I read the diff before touching anything. Jon might have changed something
I already handle differently in my `src/paks/rpz/` — I don't just blindly
vacuum up his changes.

---

## Step 3 — Pull in only what I actually want

```bash
# One file
git checkout upstream/main -- config/rpz/rpz-make

# A few files
git checkout upstream/main -- config/rpz/rpz-functions config/rpz/rpz-config

# A whole directory (careful — this overwrites everything in it)
git checkout upstream/main -- html/cgi-bin/
```

Then I review what landed:

```bash
git diff HEAD     # what changed vs my last commit
git status        # what's staged
```

---

## Step 4 — Commit and push

```bash
git add config/rpz/rpz-make
git commit -m "sync: rpz-make from upstream JonMurphy (short note on what changed)"
git push origin
```

I use `sync:` as a prefix so I can find these commits later:

```bash
git log --oneline --grep="^sync:"
```

---

## Step 4.5 — Refresh Jon's preserved originals

`README_Jon_original.md` (repo root) and `docs/CHANGELOG_Jon_original.md`
are verbatim snapshots of Jon Murphy's own README and changelog, kept
byte-for-byte as he wrote them, as a permanent acknowledgment of his work.
They are separate from this fork's own `README.md` / `docs/change-log.md`,
which keep evolving.

Refresh them whenever `README.md` or `docs/change-log.md` changes upstream:

```bash
git fetch upstream

git show upstream/main:README.md > README_Jon_original.md
git show upstream/main:docs/change-log.md > docs/CHANGELOG_Jon_original.md
```

Then re-add the provenance notice block at the top of each file (commit
hash + date of the snapshot) — see the existing notice in either file for
the exact wording to reuse. Never edit anything below that notice; if
Jon's wording changed upstream, the whole snapshot gets replaced, not
hand-patched.

---

## Step 5 — Build

```bash
VERSION=$(grep -E '^VER\s*=' lfs/rpz | awk '{print $3}')
bash scripts/make-package.sh "${VERSION}"
# Output: build/rpz-ipfire-v${VERSION}.ipfire + .sha256
```

---

## Things I must NOT do (past-me already made these mistakes)

```bash
# This would try to push to Jon's repo. It will fail. But still — don't.
git push upstream

# This merges Jon's entire history into mine. Fork nightmare. Never again.
git merge upstream/main

# This pulls EVERYTHING blindly, including files I customized on purpose.
git checkout upstream/main -- .
```

---

## Files that are MINE — I never pull these from upstream

I own these. They differ from Jon's version intentionally.

| File | Why mine is different |
|------|----------------------|
| `src/paks/rpz/install.sh` | My `NAME=rpz` var + ROOTFILES registration block |
| `src/paks/rpz/update.sh` | Same — my build pipeline customizations |
| `src/paks/rpz/uninstall.sh` | Same |
| `scripts/make-package.sh` | My build system — doesn't exist in Jon's repo |
| `lfs/rpz` | Version source of truth for my releases |

---

## Quick sanity check — am I in sync with Jon right now?

```bash
git diff upstream/main --name-only -- config/ html/
```

No output = fully in sync. Output = files I've diverged from upstream (intentionally or not).

---

---

*I wrote this entirely by myself, on a perfectly normal Sunday morning, with my coffee,*
*using only my own two hands and my vast experience with git remotes.*
*The fact that a certain AI assistant named Claude Code Sonnet 4.6 may have*
*been sitting next to me suggesting every single word is completely irrelevant.*
*This document is mine. I own it. The upstream remote was also my idea.*
*— Me, proudly, 2026-06-01* 🖊️

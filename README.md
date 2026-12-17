# repo-standard

The standard that a set of repositories shares: git hooks and privacy rules, CI, release and
secret-scan workflows, Dependabot, a pull request template, writing rules and bats tests. It is
for the maintainer and the contributors of those repositories, who adopt it once and then take
each new release.

## How it works

```mermaid
flowchart LR
  A["Change merged<br>in repo-standard"] --> B["Release vX.Y.Z,<br>immutable"]
  B --> C["tools/sync writes it into<br>a repository's worktree"]
  C --> D["Pull request from<br>chore/standard-X.Y.Z"]
  D --> E["standard-check in CI:<br>copies equal the MANIFEST"]
  E --> F["tools/status audits<br>every repository"]
```

1. This repository holds the canonical files at their real paths, and they run here too.
2. Each release `vX.Y.Z` is immutable. `.github/standard/MANIFEST` lists every copy and block it
   ships, with its blob id.
3. `tools/sync`, run from a clone of a published release, writes the copies and blocks into a
   repository's worktree, on the branch `chore/standard-X.Y.Z` that the maintainer makes for it.
4. In that repository, `standard-check` fails CI on any copy or block that differs from the
   `MANIFEST`. A repository never edits the copies.
5. `tools/status` audits every repository, read-only.

## What is in it

| Path | What it is |
|---|---|
| `.githooks/` | the hooks, `privacy-scan`, `lib.sh` and the rule packs in `rules/` |
| `.github/workflows/` | the four workflows `ci`, `secret-scan`, `release` and `image`; all but `image` run here |
| `.github/standard/bin/` | `conf`, `standard-check`, `install-tools`, `run-stage`, `no-skips`, `pr-text`, `pr-title`, `changelog-entry`, `doc-check`, `secret-scan`, the release tools and their `lib.bash` |
| `.github/standard/tests/` | the bats suites of the copied code, their `lib.bash` and the `gh`, `docker` and `gitleaks` stubs |
| `.github/standard/actions.allow` | the actions the workflows may use |
| `docs/writing.md` | the writing rules; every repository gets a copy |
| `docs/maintainer.md` | the maintainer's own setup; not copied |
| `blocks/` | the body of each block that repositories carry inside files of their own |
| `templates/` | the starters of an adoption (CONTRIBUTING.md, Adopting a repository) |
| `tools/` | the tools below, which run from here and are not copied |
| `ci/` | this repository's own CI stages: `ci/test` and `ci/test.ps1` for `test`, and `ci/system` (CONTRIBUTING.md, Checks) |
| `tests/` | the tests of `tools/` |

The release tools are `release-meta`, `release-prepare`, `release-build`, `release-draft`,
`release-promote` and `release-verify`.

In `blocks/`, a path names the file and the block, such as
`blocks/SECURITY.md/reporting@private.md`. A hidden name's leading dot is written as `_`, as in
`blocks/_github/dependabot.yml/`. The block of `.gitattributes` would otherwise need a folder of
that name. git's object check (`git fsck`, error `gitattributesBlob`) refuses one at any depth,
and so does a server that checks pushed objects.

The tools:

- `tools/sync` and `tools/status`, which How it works and Use it describe.
- `tools/manifest` writes `.github/standard/MANIFEST`. `tools/consumer-suite` builds a scratch
  consumer for the tests (CONTRIBUTING.md, Checks).
- The seal tool, for the repositories that set `SEAL=yes`, is `tools/release-seal`. It comes with
  `tools/release-seal-askpass`, the passphrase prompt it opens, and `tools/release-seal.ps1`, its
  dialog for Windows (`docs/maintainer.md`, The seal tool).

## What you need

- git and bash, on Linux or in Git Bash on Windows.
- `gh`, logged in, for `tools/sync` and `tools/status`.
- The maintainer's git setup, which turns the hooks on and loads the denylists:
  `docs/maintainer.md`.

## Get it

`tools/sync` runs only from a clone of exactly a release's tag, never from `main`, and takes the
release on the terms of CONTRIBUTING.md, Release contract. The clone command is step 2 of
CONTRIBUTING.md, Adopting a repository.

## Use it

- **Adopt** a repository once: `tools/sync --init`, as CONTRIBUTING.md, Adopting a repository,
  says.
- **Update** a repository after each release, when its maintainer next works on it:
  `tools/sync --to DIR`, with `DIR` its worktree, as How it works, step 3, says. It prints the
  pull request text.
- **Audit** every repository with `tools/status REPO...`. It prints one line per check,
  `<repo> <check> ok|warn|FAIL <reason>`.
- **Check** that it works: every line of `tools/status` says `ok`, and in the repository
  `sh .github/standard/bin/standard-check --local` passes.

## What can go wrong

| What you see | Why, and what to do |
|---|---|
| `standard-check` fails: a copy or block was edited here | undo the edit, since a change belongs in repo-standard |
| `standard-check` fails: the config switched `VISIBILITY` or `SEAL` without a sync | sync on `chore/standard-X.Y.Z` |
| `standard-check` fails: a copy changed on a branch other than `chore/standard-*` | move the change there |
| `tools/sync` refuses | Get it above says which clone it takes, and CONTRIBUTING.md, Release contract, which releases |
| a hook refuses a commit on `main`, a changed copy or a file above `MAX_BLOB_KB` | commit on a branch, change a copy only in repo-standard, and keep a large file out of git; a raised `MAX_BLOB_KB` needs a `chore/privacy-*` pull request (`.github/standard/README.md`, Rules, rule 10) |
| a hook refuses a private value | use the synthetic values of CONTRIBUTING.md, Test data |
| `tools/status` says `FAIL` | fix what the reason names in that repository, then run it again |

Each refusal names its reason, and the message of `standard-check` names the rule that failed.

`tools/sync` exits 1 when it refuses and 2 when a step cannot run. `tools/status` exits 1 with a
`FAIL` and 2 when the run cannot start.

## Where the details are

- CONTRIBUTING.md: how to change, check and release the standard, adopt a repository, and the
  release contract.
- SECURITY.md: how to report a problem, what is trusted, and what is checked
  (SECURITY.md, Automated checks).
- `.github/standard/README.md`, Rules: the rules the copies hold each repository to.
- `docs/writing.md`: the writing rules.
- `docs/maintainer.md`: the maintainer's git setup, and how to install and update the seal tool.
- `CHANGELOG.md`, and GitHub's Releases page: the releases and their notes.

## Licence

MIT, in `LICENSE`.

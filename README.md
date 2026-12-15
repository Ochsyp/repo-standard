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
   repository, on a branch `chore/standard-X.Y.Z`.
4. In that repository, `standard-check` fails CI on any copy or block that differs from the
   `MANIFEST`. A repository never edits the copies.
5. `tools/status` audits every repository, read-only.

## What is in it

| Path | What it is |
|---|---|
| `.githooks/` | the hooks, `privacy-scan`, `lib.sh` and the rule packs in `rules/` |
| `.github/workflows/` | the four workflows `ci`, `secret-scan`, `release` and `image`, which also run here |
| `.github/standard/bin/` | `conf`, `standard-check`, `install-tools`, `run-stage`, `no-skips`, `pr-text`, `pr-title`, `changelog-entry`, `doc-check`, `secret-scan`, the release tools and their `lib.bash` |
| `.github/standard/tests/` | the bats suites of the copied code, their `lib.bash` and the `gh`, `docker` and `gitleaks` stubs |
| `.github/standard/actions.allow` | the actions the workflows may use |
| `docs/writing.md` | the writing rules, which every repository gets as a copy |
| `docs/maintainer.md` | the maintainer's git setup and the seal tool's install; not copied |
| `blocks/` | the body of each block that repositories carry inside files of their own |
| `templates/` | the starters of an adoption (CONTRIBUTING.md, Adopting a repository) |
| `tools/` | the tools below, which run from here and are not copied |
| `ci/` | this repository's own CI stages: `ci/test` and `ci/test.ps1` for `test`, and `ci/system` (CONTRIBUTING.md, Checks) |
| `tests/` | the tests of `tools/` |

The release tools are `release-meta`, `release-prepare`, `release-build`, `release-draft`,
`release-promote` and `release-verify`.

In `blocks/`, a path names the file and the block, such as
`blocks/SECURITY.md/reporting@private.md`. A hidden name's leading dot is written as `_`, as in
`blocks/_github/dependabot.yml/`. git refuses a folder named `.gitattributes`, which the block
of that file would need otherwise.

The tools:

- `tools/sync` writes a release into a repository (CONTRIBUTING.md, Adopting a repository), and
  `tools/status` audits the repositories.
- `tools/manifest` writes `.github/standard/MANIFEST`. `tools/consumer-suite` builds a scratch
  consumer, a throwaway repository that holds only the copies, for the tests (CONTRIBUTING.md,
  Checks).
- The seal tool, for the repositories that set `SEAL=yes`, is `tools/release-seal`. It comes with
  `tools/release-seal-askpass`, the passphrase prompt it opens, and `tools/release-seal.ps1`, its
  dialog for Windows (`docs/maintainer.md`, The seal tool).

## What you need

- git and bash, on Linux or in Git Bash on Windows.
- `gh`, logged in, for `tools/sync` and `tools/status`. Both only read GitHub.
- The maintainer's git setup, which turns the hooks on and loads the denylists:
  `docs/maintainer.md`.

## Get it

A repository takes the standard from a published release, never from `main`: `tools/sync`
refuses a clone that is not exactly the tag of its `VERSION`. CONTRIBUTING.md, Adopting a
repository, gives the clone command and every step of a first adoption.

## Use it

- **Adopt** a repository once: `tools/sync --init`, as CONTRIBUTING.md, Adopting a repository,
  says.
- **Update** a repository after each release, when its maintainer next works on it. From a clone
  of the published tag, `tools/sync --to DIR` writes the release into the worktree `DIR`, which
  is on a branch `chore/standard-X.Y.Z`. It prints the pull request text.
- **Audit** every repository with `tools/status REPO...`. It prints one line per check,
  `<repo> <check> ok|warn|FAIL <reason>`.
- **Check** that it works: every line of `tools/status` says `ok`, and in the repository
  `sh .github/standard/bin/standard-check --local` passes.

## What can go wrong

| What you see | Why, and what to do |
|---|---|
| `standard-check` fails on a copy or block | it was edited in the repository; undo the edit, since a change belongs in repo-standard |
| `tools/sync` refuses | the message says why; Get it above says which clone it takes, and CONTRIBUTING.md, Release contract, which releases |
| a hook refuses a commit | the change holds a private value; use the synthetic values of CONTRIBUTING.md, Test data |
| `tools/status` says `FAIL` | the line names the repository, the check and the reason |

`tools/sync` exits 1 when it refuses and 2 when a step cannot run. `tools/status` exits 1 with a
`FAIL` and 2 when the run cannot start.

## Where the details are

- CONTRIBUTING.md: how to change, check and release the standard, adopt a repository, and the
  release contract.
- SECURITY.md: how to report a problem, what is trusted, and what is checked
  (SECURITY.md, Automated checks).
- `.github/standard/README.md`, Rules: the rules the copies hold each repository to.
- `docs/writing.md`: the writing rules.
- `docs/maintainer.md`: the maintainer's git setup, and how to install the seal tool.
- `CHANGELOG.md`, and GitHub's Releases page: the releases and their notes.

## Licence

MIT, in `LICENSE`.

# repo-standard

The repository standard shared by the owner's repositories: git hooks and privacy rules, CI,
release and secret-scan workflows, Dependabot, a pull request template and bats tests. This
repository holds the canonical files at their real paths and publishes immutable versions
`vX.Y.Z`. Repositories adopt a published version with `tools/sync` and never edit the copies.
`.github/standard/MANIFEST` lists them.

## Layout

- `.githooks/`: the hooks, `privacy-scan`, `lib.sh` and the rule packs in `rules/`.
- `.github/workflows/`: the four canonical workflows, which also run here: `ci`, `secret-scan`,
  `release` and `image`.
- `.github/standard/bin/`: `conf`, `standard-check`, `install-tools`, `run-stage`, `no-skips`,
  `pr-text`, `pr-title`, `changelog-entry`, `doc-check`, `secret-scan`, the release tools `release-meta`,
  `release-prepare`, `release-build`, `release-draft`, `release-promote` and `release-verify`,
  and their `lib.bash`.
- `.github/standard/tests/`: the bats suites of the vendored code, their `lib.bash` and the
  `gh`, `docker` and `gitleaks` stubs. `.github/standard/actions.allow`: the actions the
  workflows may use.
- `docs/writing.md`: the writing rules, which every repository gets as a copy.
- `blocks/`: the canonical body of each block that repositories carry inside files they own,
  such as `blocks/SECURITY.md/reporting@private.md`. A hidden name's leading dot is written as `_`
  there (`blocks/_github/dependabot.yml/`), since git refuses a folder named `.gitattributes`.
- `tools/manifest`: writes `.github/standard/MANIFEST`. `tools/consumer-suite`: builds a scratch
  consumer (CONTRIBUTING.md, Checks). `tests/` holds the tests of `tools/`.
- `tools/sync` (CONTRIBUTING.md, Changing the standard and Adopting a repository) and
  `tools/status`, the read-only audit of the repositories (SECURITY.md, Automated checks).
- `tools/release-seal`, `tools/release-seal.ps1` and `tools/release-seal-askpass`: the seal tool
  of the repositories with `SEAL=yes`, its dialog for Windows, and the passphrase prompt it opens
  (CONTRIBUTING.md, Release contract).
- `templates/`: the starters of an adoption (CONTRIBUTING.md, Adopting a repository).
- `ci/test`, `ci/test.ps1` and `ci/system`: this repository's CI stages (CONTRIBUTING.md, Checks).
- CONTRIBUTING.md and SECURITY.md: the contributor guide and the security policy.

## Releases

The releases and their notes are on GitHub's Releases page and in `CHANGELOG.md`.

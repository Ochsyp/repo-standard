# Changelog

All notable changes to this project are listed here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).
Each version is the GitHub release `vX.Y.Z`.

## [Unreleased]

### Fixed

- `tools/status` no longer counts a parentless first commit that holds the MANIFEST as a direct
  push to `main`. The history line names it; in a private repository, with no ruleset against a
  force push, a new first commit shows only as a new SHA there

## [2.2.2] - 2026-12-18

### Migration

- A repository that comes from 2.2.1 changes nothing by hand. The sync rewrites the copied files
  and the blocks of `CONTRIBUTING.md` and `SECURITY.md`
- The workflow block no longer names `phase/` branches. The hooks never checked branch kinds, so
  a branch named that way still works
- A private repository that goes public later follows the order of steps in
  `.github/standard/README.md`, Sync. The CONTRIBUTING standard block no longer holds them
- A zip, tar or stack release that the generic archive builds, with no `ci/release-build` of its
  own, loses a folder whose every file export-ignore keeps out, such as `docs/` with only
  `docs/writing.md` in it. Every other file of the archive stays the same, byte for byte
- A repository whose README lacks a short layout, one line per folder, can add one, as
  `docs/writing.md` now says. No check asks for it
- A repository that comes from 2.2.0 or older also takes the Migration steps of
  [2.2.1](https://github.com/Ochsyp/repo-standard/releases/tag/v2.2.1) and those it names
- The seal tool's files are the same as in 2.2.1. A seal tool on 2.2.1 needs no update; an older
  one takes `release-seal update` to 2.2.2, which installs the same files as 2.2.1

### Changed

- README, SECURITY, `docs/maintainer.md` and CONTRIBUTING's own text say each thing once; the
  other places point there. Two hard sentences are simpler
- The workflow block names no phase branches and no next phase any more
- The steps for making a private repository public move from CONTRIBUTING's standard block to
  `.github/standard/README.md`, Sync, so a repository created public does not carry them
- SECURITY's Automated checks say what the release workflow does only where
  `.github/standard.conf` does not set `RELEASE_KIND=legacy`
- `docs/writing.md` says that a short repository layout, one line per folder, stays in the
  README, and describes internal codes in words instead of examples
- The shipped texts say seven things once instead of twice, and one hard sentence is simpler

### Fixed

- CONTRIBUTING's Release contract no longer says that the archive leaves out `CONTRIBUTING.md`; it
  leaves out `.gitignore` and `.gitleaksignore` too
- A generic release archive no longer holds an empty folder, such as `docs/` when export-ignore
  keeps out its only file
- `doc-check --changed` no longer counts a length finding as the branch's when only its numbers
  changed, as after a sync that grows a block of an over-long README. The full check lists it
- A comment line in `.githooks/lib.sh` is no longer wider than 100 columns

## [2.2.1] - 2026-12-17

### Migration

- A repository that comes from 2.2.0 changes nothing by hand. The sync rewrites the copied files
  and blocks, the pull request template included, which no longer has a Phase section.
- One test is stricter: the copied `lint.bats` holds each `FROM` line of a root `Dockerfile` to
  its sha256 digest. A repository whose root `Dockerfile` names an image without one fails its
  lint stage until it pins it as `NAME:TAG@sha256:DIGEST`.
- A repository whose own `ci/test.ps1` came from the PowerShell starter can add the starter's new
  check `$result.Result -ne 'Passed'`, so that a test file that does not load fails the run.
  Nothing fails without it.
- `doc-check` may show more `internal-code` warnings, also for new `CHANGELOG.md` lines. They are
  warnings unless `DOC_CHECK=fail`, and the sync pull request adds none.
- A repository that comes from 2.1.1 or older also takes the Migration steps of
  [2.2.0](https://github.com/Ochsyp/repo-standard/releases/tag/v2.2.0) and those it names.
- The maintainer's seal tool takes 2.2.1 by `release-seal update`, its first real use. The first
  call prints the change of the three files and a code; a second call with `--accept CODE`
  installs them.

### Changed

- `doc-check` finds more internal numbers: `d`, `c` and `i` ones as it found `r` ones, and an
  answer such as `Q2 = A`. It reads the new `CHANGELOG.md` lines too, which become the release
  notes.
- The pull request template, the workflow block and the texts of `release-prepare` and
  `tools/sync` no longer ask for a phase; `changelog-entry` no longer has a form for one. Old
  `(phase N)` lines still pass.
- `lint.bats` also holds the `FROM` lines of a root `Dockerfile` to their sha256 digest: the one
  check that gets stricter. Each finding names the file and the line. `scratch` and an earlier
  stage pass, and an option such as `--platform` is skipped.

### Fixed

- A zip release's dry run failed on Windows with "the archive holds no …/VERSION": Git for
  Windows dropped `unzip`. `lib.bash` now reads a zip there with Windows' own `tar.exe`.
- `release-build` and `release-verify` say "the archive holds no FILE" only when the archive reads
  and lacks FILE; otherwise "cannot read ARCHIVE:" and the reason.
- `release-build --compare` of a zip says that it needs `unzip` where there is none.
- The Windows test job reads a real zip, so a program the release tools need that leaves Git
  Bash fails CI.
- The `release` workflow's dry run also runs when `lib.bash` or `conf` changes.
- The config template's `PRIVACY_ALLOW` and `PRIVACY_HISTORY_ACCEPT` examples name the kind
  `ipv4-private`; with `ipv4`, which no pack has, they did not parse once uncommented.
- The `ci/test.ps1` starter fails when a test file does not load: Pester counts that as a failed
  container, not a failed test. A repository that copied the starter can add the same check.
- `standard-check` fails when its search for gitleaks' inline allow marker cannot run.
- `install-tools` refuses a kept bats clone with changed files.
- `tools/sync` checks that GitHub's tag names the clone's commit.
- The README no longer says that `image` runs here, and CONTRIBUTING.md names `LICENSE` as the
  one copy that names the owner.
- SECURITY.md says that bats is checked by its tag's commit, not by SHA-256.
- docs/maintainer.md says that the seal update checks for a release drafted by GitHub Actions.
- `image.yml` says that the push builds again from the layers the smoke builds left, not "no cache".
- repo-standard's release archive keeps `CONTRIBUTING.md`, which its README sends readers to.
- The seal tool and its documents name the program `ksshaskpass`, not a desktop.
- The pull request template's line on private data is two sentences, not one of 38 words.

## [2.2.0] - 2026-12-16

### Migration

- A repository that comes from 2.1.0 or 2.1.1 changes nothing by hand. From 2.1.1 the sync
  rewrites the copies of `doc-check`, its tests, the copied README and `docs/writing.md`. From
  2.1.0 it also rewrites the tests' `gh` stub and, where the repository makes releases,
  `release.yml` and the Releasing block of CONTRIBUTING.md, as the notes of 2.1.1 say.
- `doc-check` may now report long table cells in the repository's own documents, as the new
  check `table-cell`. They are warnings unless `DOC_CHECK=fail`. Even then the sync pull request
  passes, since it changes no cell of the repository's own; shorten them when that text is edited.
- A repository that comes from 2.0.0 or older also takes the Migration steps of
  [2.1.0](https://github.com/Ochsyp/repo-standard/releases/tag/v2.1.0): its own shell scripts
  pass ShellCheck 0.12.0. One from 1.5.1 or older also takes those of
  [2.0.0](https://github.com/Ochsyp/repo-standard/releases/tag/v2.0.0): a zip, tar or stack
  release holds `NAME-X.Y.Z/VERSION`.
- The maintainer's installed seal tool has no `update` yet. So the maintainer installs 2.2.0 by
  the hand steps of `docs/maintainer.md`, The seal tool, First installation, whose step 4 shows
  the change of the three files before the move. Later releases come in by `release-seal update`.

### Added

- `release-seal update` replaces the seal tool's three files with those of a newer release of
  repo-standard. Its first call checks the release and prints the change and a code; only a
  second call with `--accept CODE` installs. `seal` refuses while an update has not finished.
- `doc-check` reports a table cell of more than 30 words as `table-cell`. Under `DOC_CHECK=fail`
  a branch fails when it adds or changes one, or renames its column.
- docs/writing.md: a block of commands that a reader pastes stops at its first failure.

### Changed

- The length budgets of `doc-check` leave out the lines inside a Mermaid diagram, so a README or
  another document with diagrams may count fewer lines.
- The copied README's test commands stop when `install-tools` fails, so no test runs with
  another bats.

### Fixed

- docs/maintainer.md: a seal tool without `update` is replaced by the hand steps, which again
  show the change of its three files before the move and remove an unfinished update's mark.
- SECURITY.md, Trust model, names AWS's public mirror, from which CI pulls an image by digest.

## [2.1.1] - 2026-12-16

### Changed

- The tests' `gh` stub also prints a reply's `.err` file on stderr, so a test can make a stubbed
  call print gh's own error, such as its 404 message

### Fixed

- `tools/status` fails or warns, instead of saying ok, when GitHub cannot give a list or answer
  it needs: pull requests, releases, runs, the MANIFEST, the config, commits, advisories
- A 404 stays an answer in `tools/status`: no release workflow, no MANIFEST, config or branch
  main yet, or an action without releases
- A sweep of `tools/status` that cannot read a list saves no progress, so its next run reads the
  same pull request texts and release notes again
- The sweep also scans `refs/pull/N/head`, which outlives its merged branch. Its first run scans
  every earlier pull request's head once and may report old findings
- The seal tool's install steps download into a new, empty folder and verify there, the
  attestation too. They audit repo-standard and read the change before they replace an installed
  tool. SECURITY.md says what verifying proves and what only reading the change catches
- The seal tool keeps a seal in its mirror only once the remote has it. After an interrupted
  push, `versions` and `check` never count a seal that the remote does not have
- The seal tool recognises a moved tag also when git speaks another language. An installed seal
  tool gets this fix and the one above only when the maintainer updates it, by the steps of
  `docs/maintainer.md`, The seal tool
- The `release` workflow checks an edited older release only against the tags below it. An edit
  runs the workflow of the release's own tag, so this holds for releases made with this version
  or later
- `tools/status` checks the verify run of the newest release's tag, not the newest run of any
  release. A failed run of an edited older release no longer counts as the newest one's
- `doc-check --changed` shows a finding of the whole file, such as a length budget, only when
  the merge base lacks it or has another text. A sync then brings no such finding of its own
- `docs/writing.md` names the line that marks a runbook, `<!-- doc-check: runbook -->`, and says
  that `doc-check` also checks the internal codes in tables
- Releasing, step 1, says to run `release-prepare X.Y.Z` on a branch made first, and what it
  writes and prints. SECURITY.md names the sweep's mirror fetch and the images CI pulls

## [2.1.0] - 2026-12-16

### Migration

- A repository that comes from 1.5.1 or older also takes the Migration steps of
  [2.0.0](https://github.com/Ochsyp/repo-standard/releases/tag/v2.0.0): a zip, tar or stack
  release must hold `NAME-X.Y.Z/VERSION`
- CI lints with ShellCheck 0.12.0, so a repository's own shell scripts pass 0.12.0 before it
  syncs. It adds SC2336 (`cp -r`) and SC2337 (a pipe into `grep -q` under `pipefail`), and
  SC2115 now flags `rm "$dir"/*` too. `.github/standard/bin/install-tools shellcheck` installs it

### Added

- `doc-check --changed [BASE]` shows only the findings a branch brings since its merge base with
  BASE, and says how many older ones it hides. CI uses it on pull requests
- `doc-check --warn` shows every finding as a warning, whatever `DOC_CHECK` says. CI uses it on
  main, in the weekly run and before a release, so an older finding never fails them
- `tools/status` fails a public repository whose private vulnerability reporting is off or cannot
  be read, since the copied `SECURITY.md` sends reporters there. Step 9 of Adopting a repository
  in `CONTRIBUTING.md` turns it on

### Changed

- Under `DOC_CHECK=fail`, `pre-push` refuses only a `doc-check` finding that the pushed branch
  brings, checked against the remote's default branch as CI checks a pull request
- The shared test helper `make_repo` builds its template in a folder of its own and renames it
  into place, so a local `bats --jobs N` run no longer copies a half-built repository. CI still
  runs the suites one test at a time
- `install-tools` pins ShellCheck 0.12.0 instead of 0.11.0
- A ShellCheck test that runs another ShellCheck than the pinned one prints a note with the
  version CI runs and the command that installs it

## [2.0.0] - 2026-12-15

### Migration

- The first number rose because one rule can make a repository change a file of its own: a zip,
  tar or stack release must now hold `NAME-X.Y.Z/VERSION` with its version
- A repository whose own `ci/release-build` packs a list of its own adds `VERSION` to that list,
  before or in its sync pull request, whose dry run fails without it. A `ci/release-check` or a
  test of its own that lists the archive's members takes `VERSION` too. The generic build of
  `git archive` holds it already

### Added

- `docs/writing.md`, the writing rules: the basics, seven rules for the shape of a document, and
  what `doc-check` checks. Every repository gets it as a copy, kept out of its release archive
- `doc-check` holds README, CONTRIBUTING, SECURITY, docs/ and new CHANGELOG bullets to those
  rules in the `standard` job. It warns by default; `DOC_CHECK=fail` fails CI and the push
- `pre-push` runs `changelog-entry --push` on each pushed branch. It refuses a CHANGELOG.md line
  that CI would refuse for its form, so the fix goes in before the push. A branch without its
  entry still goes through; CI requires the entry
- `release-verify` requires `NAME-X.Y.Z/VERSION` in the release archive to hold the one line
  `X.Y.Z` of the tag. An archive without it fails the `verify` job, so a `ci/release-build` that
  packs a list of its own must add `VERSION`
- `release-build` holds the archive's `VERSION` to the same rule before the draft, for
  `ci/release-build` and the generic build alike. A build that leaves it out fails the dry run of
  its pull request, the sync to this version included, not the `verify` job after the publish
- The seal tool runs on Linux, in a terminal: outside Windows `release-seal-askpass` asks for the
  passphrase in KDE's `ksshaskpass`, and says so when it is missing. On Windows the dialog and its
  shortcut stay as they are
- `release-seal` always asks through its own `release-seal-askpass` and ignores an `SSH_ASKPASS`
  the desktop session sets; `RELEASE_SEAL_ASKPASS` names another prompt program
- `release-build --compare DIR` builds the checked-out commit and compares it with a draft's
  assets in `DIR`, file by file. Another zlib packs the same files into other bytes, so the
  archive passes when its entries are equal, and the tool says when only the compression differs
- `release-build --compare DIR --out KEEP` keeps that local build in `KEEP`, as `--out` writes
  it, whether the compare passes or fails, so the entry that differs can be looked at. A `KEEP`
  that is not empty or lies in `DIR` is refused before the build
- `CI_SYSTEM_ARCH` in `.github/standard.conf` picks the architectures of the `system` job:
  `amd64` (the default), `arm64` or both. Each one runs as its own job on GitHub's Linux runner
  of that architecture, and all-passed waits for every one. On arm64, `install-tools` has no lint
  tools, but bats and Docker work. Each extra job costs Actions minutes in a private repository

### Changed

- README, CONTRIBUTING, the blocks and the copied README follow `docs/writing.md`, with diagrams
  of the release and the sync. The blocks name the maintainer's audit, not `tools/status`, and
  the hooks' CHANGELOG check; the maintainer's setup is in `docs/maintainer.md`
- The pull request template's comments explain the release impact and the checks on the target
  in place of pointers, and the copied README lists the `RELEASE_KIND` values
- The `system` check is now named `system (amd64)`, or `system (arm64)` for the arm64 job. The
  rulesets require only `all-passed` and `scan`, so they need no change
- repo-standard's own config accepts, in its history only, the made-up disk names of the disk
  pack's early tests, so the weekly scan can use the disk pack next. Nothing that ships changes
- repo-standard's own config turns on the packs `base`, `disk` and `vm`, so its hooks refuse a
  disk or VM value in a copy before the commit, not first in CI. Nothing that ships changes

### Fixed

- `install-tools` retries a refused download too, since one 403 failed a CI run. Every retry
  waits two seconds, or longer when the host asks; a wrong version still fails, a few seconds
  later. It needs curl 7.71.0 or later

## [1.5.1] - 2026-12-11

### Fixed

- `install-tools` checks the version that ShellCheck, hadolint and gitleaks report without a pipe
  into `grep -q`. Under `pipefail`, a `grep -q` that stops reading early can let the tool die of
  SIGPIPE and fail a good install; ShellCheck 0.12.0 reports this as SC2337. A tool that does not
  run now fails with its own message. A new lint test refuses such a pipe in the standard's bash
  tools and in its tests that set `pipefail`

## [1.5.0] - 2026-12-07

### Changed

- The dependabot block asks for no cooldown: a repository's own entries get an update as soon as
  it is published. repo-standard's own github-actions entry drops its 7-day cooldown, and
  `tools/sync` notes on every run a `cooldown:` that a repository's `.github/dependabot.yml`
  still sets, so its adoption deletes it
- README.md, CONTRIBUTING.md and SECURITY.md repeat less. The README's Checks section is gone:
  CONTRIBUTING.md, Checks, takes the facts only the README had. Test data lists every synthetic
  value that the rule packs never match or exempt. The seal tool's behaviour has one home, and the
  others link to it; SECURITY.md still states its own trust conditions. That pass changes no block
  and no copied file
- The texts say what an adoption needs. The `standard` block says that a block, like a copy,
  changes only on a `chore/standard-*` branch, and that a pull request that switches `VISIBILITY`
  or `SEAL`, or moves off `RELEASE_KIND=legacy`, is such a change. The `sealed-releases` block lets
  a host that runs a pinned release have the seal verified on the change that moves the pin. The
  copied README says that under `RELEASE_KIND=legacy` the release workflows are the repository's
  own. CONTRIBUTING.md, Adopting step 9, gives the PUT line for a ruleset that exists already
- The blocks repeat less: how the hooks get turned on and the denylists loaded, and what any other
  clone of this repository, such as one made from a local path, needs, live in Guard rails, and
  Workflow points there. Guard rails also says what the hooks do there without a denylist. That only
  the maintainer publishes a release is said once, at the top of Releasing, and the seal variant
  points to `SECURITY.md`, Sealed releases, for what a seal is for. Guard rails no longer repeats
  where release tags come from, and the copied README points to Workflow, step 3, for which pull
  requests add a `CHANGELOG.md` line, and says where a legacy repository's release steps are. Its
  rules 2 to 4 name the `actions.allow` exception for a legacy release workflow, and say that the
  releasing block is not checked under `RELEASE_KIND=legacy`. repo-standard's own `SECURITY.md` says
  the seal tool's fetch and push, and the release terms, once each
- The `standard` block points to rule 10 for what needs a `chore/privacy-*` pull request of its
  own, and names a switch to `RELEASE_KIND=legacy` as one such change

### Fixed

- `tools/status` raises no false alarm in three cases. It reads a branch ruleset that differs a
  second time before it fails, since one flaky API answer once showed the standard ruleset as
  another. A ci, secret-scan or verify run that has not ended yet is a warn with its status, not
  "ended with none". A secret scan started by hand on `main` counts like the weekly one
- `standard-check` rule 7 skips a release workflow under `RELEASE_KIND=legacy`, as rules 2 to 4
  already do: a legacy repository changes its own `release.yml` or `image.yml` on any branch. A
  refusal of rule 7 now names each copy and block that changed, and a deleted file that held a
  block is refused like a changed one, where rule 7 could stop with "cannot read" before

## [1.4.0] - 2026-11-27

### Added

- `tools/status --checks settings`, where the config says `SEAL=yes`: a tag ruleset must keep
  every login from deleting or moving a `seal/*` tag (target tags, `refs/tags/seal/*`, the rules
  deletion and update, active, no bypass), and no active tag ruleset may block creating a seal.
  Otherwise the check fails
- `tools/sync` notes a block that exists only as a seal variant, such as `SECURITY.md`'s
  `sealed-releases`, when it stays in a repository whose config does not say `SEAL=yes`, since
  `standard-check` refuses it there
- repo-standard's `CONTRIBUTING.md` has "Adopting a repository": every step of a first adoption,
  the GitHub settings as one `gh` line each, the order for a repository that seals (public, tag
  ruleset, `SEAL=yes`), and the maintainer's git setup with its includeIf lines
- `templates/github/ruleset.json`, `seal-ruleset.json` and `selected-actions.json`: the branch
  ruleset, the seal-tag ruleset and the Actions allow-list as files for `gh api --input`. Tests
  hold them to the lines `tools/status` wants and to `actions.allow`
- `tools/sync --init` ends with the target's own `standard-check`, `privacy-scan` and
  `release-meta`, run on what it staged, and relays what they find as notes, by place and kind

### Changed

- The `sealed-releases` and `releasing@seal` blocks say that a tag ruleset on GitHub enforces
  that a seal never moves and is never deleted, and how the maintainer sets it
- A seal is optional for everyone but the maintainer: the `sealed-releases` and `releasing@seal`
  blocks and the config template say that the maintainer's own hosts install sealed releases
  only, and that anyone else downloads and installs a release without a seal
- The `releasing` blocks' first step says that `release-prepare` writes the release pull
  request, not who opens it
- `tools/sync --init` adds the dependabot `github-actions` entry at `open-pull-requests-limit: 0`
  to an existing `.github/dependabot.yml` that lacks it, right below the block, instead of only
  noting it
- The PowerShell starters `templates/ci/powershell/test.ps1` and `lint.ps1` read the Pester and
  PSScriptAnalyzer versions from the copied `install-tools`, as repo-standard's own `ci/test.ps1`
  does, so a new pin there needs no edit in a repository's own stages
- `tools/status --checks settings` only warns about an extra Actions allow-list entry while the
  config says `RELEASE_KIND=legacy`: a legacy release workflow may need it until the release
  adoption

### Fixed

- Texts that were no longer true:
  - the release tarball leaves out `.editorconfig`, `.gitattributes` and `CONTRIBUTING.md`;
  - only `tools/sync` checks that a release is published and immutable;
  - the Release contract placeholder of `templates/CONTRIBUTING.md` asks for the hold under
    `SEAL=yes` that the seal blocks point to;
  - rule 9 is an error on the release pull request and a notice otherwise;
  - a legacy release workflow meets the general rules except `actions.allow`;
  - repo-standard's own CI comment and `conf`'s message forms;
  - the public automated-checks block says that repo-standard's `tools/status` reports a Monday
    scan GitHub turned off, the config template says that `RELEASE_KIND=image` needs
    `IMAGE_PLATFORMS`, and the README points to the adoption checklist
- A config without a `PRIVACY_RULES` line runs the `base` pack: `conf` defaults it to `base`, so
  leaving the line out no longer turns every rule pack off. An empty value still turns them off,
  in a `chore/privacy-*` pull request of its own
- `tools/status --checks settings` reads every branch ruleset and its target: one must be the
  standard ruleset on `refs/heads/main` or `~DEFAULT_BRANCH`. A ruleset with the right rules on
  another branch no longer passes
- `tools/status --checks history` looks up the pull request of GitHub's own commits too, where
  the config does not say `VISIBILITY=public`: without a ruleset, an edit made in the browser on
  `main` is such a commit
- `ci.yml` runs again when a pull request's title or body is edited, since the title becomes the
  squash commit's message
- `conf --check` refuses `RELEASE_KIND=image` without `IMAGE_PLATFORMS`, which would push an
  image that CI never smoke-tested
- `conf --check` refuses `SEAL=yes` with `VISIBILITY=private`: a private repository's plan
  offers no tag ruleset to protect the seals. Make the repository public first, or keep `SEAL`
  off
- `tools/status --checks health` fails when the weekly secret scan is no longer active or has not
  run for more than 8 days, and warns before its first run

## [1.3.1] - 2026-11-26

### Fixed

- The `disk` pack reports a `/dev/disk/by-id/` name without its folder, as `lsblk` and `ls` print
  it: a bus such as `usb-` or `ata-`, then a name with an underscore. `ntfs-serial` and
  `uuid-dashless` also report a value next to an underscore, as in a device name. A new rule,
  `udev-serial`, reports the disk serials and WWNs that udev prints or matches (`ID_SERIAL`,
  `ID_SERIAL_SHORT`, `ID_WWN`). The synthetic `5ca1ab1e` and `Synthetic` values still pass
- `conf --samples` has realistic values for these new forms and for `udev-serial`, so
  `conf --check` refuses a `PRIVACY_ALLOW` value that would exempt a real one
- `tools/status --checks settings` no longer reports a correct ruleset as "the ruleset differs
  from the standard one". Its jq filter printed a strict status-check policy of `false` as an
  empty field, since jq's `//` replaces `false` as well as `null`
- `tools/status --checks history` no longer reports the branch commits that a merge commit
  brings onto `main` as a direct push. A commit that GitHub's web-flow did not make now passes
  when GitHub links it to a pull request merged into `main`; that costs one GET per such commit.
  A commit with no such pull request is still a direct push, and one whose pull requests cannot
  be read is reported on a line of its own

## [1.3.0] - 2026-11-26

### Added

- `.github/standard/README.md` has a Rules section: the config, `standard-check`'s rules 1 to
  10, the `ci/` interface, the workflow rules, the changelog and the secret scan. Comments and
  messages that pointed to numbered sections of a document outside the repository now point there,
  or name what they mean

### Changed

- The README points to GitHub's Releases page and `CHANGELOG.md` instead of keeping a Status
  section of its own, so a release needs no README pull request afterwards
- Neutral wording in the release steps, the seal tool's install, the release tools' comments and
  `tools/status`'s ruleset message, which now says "the ruleset differs from the standard one"
- The releasing blocks say that the `release` workflow builds twice and compares only for a zip,
  tar or stack release
- `tools/sync --init` refuses a target whose `.github/standard.conf` is not committed, or differs
  from the committed one, since the hooks and `privacy-scan` read the config from HEAD. Commit
  the config on its own before the adoption's sync
- The config template's starter value is `VISIBILITY=public`
- The seal shortcut "Seal NAME release" sits in the seal tool's own install folder, outside every
  clone, not on the desktop
- repo-standard's Windows test stage runs only the suites of the code that runs on Windows:
  `conf.bats`, the `run-stage` and `install-tools` tests and the seal tool's suites. Every suite
  still runs on Linux. `ci/test.ps1` reads the pinned Pester and PSScriptAnalyzer versions from
  `install-tools`
- The SECURITY.md, guard-rails and releasing blocks, `secret-scan` and the README no longer
  promise a daily check: the maintainer checks regularly with repo-standard's `tools/status`

### Removed

- `config/private-names` and its checks: `standard-check`'s rule 9 part in repo-standard,
  `tools/sync`'s four refusals and `tools/status`'s `names` check. The denylists and the hooks
  remain the guard for names that must never be written. `tools/sync` now runs from a release
  clone without the file

## [1.2.0] - 2026-11-25

### Added

- `privacy-scan --history` names, under each finding in a file, the commits behind it: one line
  per version of the file that holds the hit, with the full SHAs of the commits whose
  `PRIVACY_HISTORY_ACCEPT` record would accept that version. Those that HEAD holds come first,
  and the others are marked as outside HEAD, since the secret scan refuses a record whose commit
  is not in the base. A version that only a merge or a ref brings in gets a line that says no
  commit can, and a denylist finding gets none. A record for any one of them accepts that
  version, once the value is checked as synthetic. Other scans, exit codes and the finding lines
  are unchanged
- The seal tool's seventh check, `configured`: `.github/standard.conf` at the release's commit
  must set `SEAL=yes`, exactly once. A release of a repository without the seal, one made before
  its repository set `SEAL=yes`, or one whose config is missing or unreadable fails the check, so
  `seal` refuses it and the dialog leaves **Seal** off. A later `SEAL=yes` on main does not make an
  older release sealable. `versions` still lists every release

### Changed

- The README's status names 1.1.0 as published, with the seal
- In repo-standard (`ROLE=source`), `standard-check` also checks the blocks in its own documents:
  markers that are there must hold the body in `blocks/` that the config selects, once and in
  order, and a document may leave a block out. The pre-commit hook runs the check when a commit
  stages `blocks/`, such a document or the config, and `sh tools/manifest` rewrites those blocks
  from `blocks/`. Its notice on a stale MANIFEST says to run `sh tools/manifest`. Consumers are
  unchanged
- The `base` pack's host-name rule exempts a label that goes on with a hyphen and a letter only
  after `.local`, as in a folder name `x.local-tools`. After `.lan`, `.internal`, `.home.arpa`
  and `.ts.net` such a name is a host name again, reported with the same value as in 1.0.1, so a
  host name followed by a hyphen and a word, such as `<host>.lan-backup`, no longer passes.
  Tracked text that holds one fails the scan at the sync. Rename a real host name; only a name
  that is no host may be exempted, with a `PRIVACY_ALLOW` line in a `chore/privacy-*` pull
  request, since the line names its value
- Plain writing of the shared text: the block bodies and the comments of the copied hooks, tools
  and tests say the same in shorter sentences, one idea each. The going-public paragraph of the
  block `standard` adds that `tools/sync` writes the public block texts, that the maintainer also
  turns on the ruleset, and that CI on `main` and `tools/status` fail until the pull request
  merges. The block `guard-rails@public` says that the ruleset blocks direct pushes and the merge
  of a pull request whose `all-passed` or `scan` check failed, without the wait for an update.
  No command, check or exit code changes
- Plain writing of repo-standard's own text: README, CONTRIBUTING and SECURITY outside the blocks,
  and the comments in `tools/`, `ci/` and `tests/`. The block `SECURITY.md#sealed-releases@seal`
  also names the seal tool's check that the config at the release's commit sets `SEAL=yes`

## [1.1.0] - 2026-11-24

### Added

- The key `SEAL` (`yes` or `no`, default `no`; never with `RELEASE_KIND=legacy`) and the profile
  `seal`: under `SEAL=yes` the block `CONTRIBUTING.md#releasing@seal` replaces `releasing` with
  the Seal step, and `SECURITY.md#sealed-releases@seal` says what the hosts check. `standard-check`
  and `tools/sync` select them, and without `SEAL=yes` a block that exists only as a seal variant
  must be absent. A repository that sets `SEAL=yes` adds the markers of `sealed-releases` to its
  `SECURITY.md` first (phase 3)
- `tools/release-seal`, the seal tool: `check` shows a published release's checks and
  facts, and `seal` signs the annotated tag `seal/vX.Y.Z` with the offline SSH key through
  `SSH_ASKPASS` only, verifies it for `maintainer` and pushes that one tag, without force, from a
  mirror of its own where no hook runs; `gh` only reads (phase 3)
- `tools/release-seal.ps1`, its dialog in Windows PowerShell 5.1 with Windows Forms, which enables
  Seal only when every check passed, and `tools/release-seal-askpass`, which shows its masked
  passphrase dialog for ssh-keygen. The three files are assets of each release, and
  `ci/test.ps1` runs their Pester tests (phase 3)
- The check `seal` of `tools/status`: the newest release that the release workflow drafted in a
  `SEAL=yes` repository warns for 24 hours without its seal, then fails; a seal off its
  release's commit, with another message, unannotated, moved or vanished fails; with
  `--allowed-signers FILE`, each seal must verify for `maintainer` in the sweep's mirror
  (phase 3)
- `tools/sync --init` prints on stderr what an adoption must still fix by hand: lines that repeat
  a configuration block, a github-actions entry that is missing or lacks limit 0, a
  `dependabot.yaml` beside `dependabot.yml`, each Markdown block appended at the end, where an
  older section on the same topic may stand beside it, the CHANGELOG line and a missing Checks
  section. The notes never quote the repository's own text, and the pull request text stays the
  same
- `tools/sync --init` and `standard-check --local` give a notice for each tracked blob above the
  `MAX_BLOB_KB` of HEAD, which is the limit the hooks apply, by id and size, with the git command
  that finds its file, and for a blob they cannot read. The notice says to raise the limit first
  in a commit of its own, and in a `chore/privacy-*` pull request once the config is on `main`.
  The size guard and every exit code stay as they are

### Changed

- The shared block `CONTRIBUTING.md#standard` gives the order in which a repository goes public:
  a pull request with `VISIBILITY=public` and the public block texts, the switch on GitHub with
  the security settings those texts promise, a new commit that reruns its checks, then that merge
  before any other

### Fixed

- `privacy-scan` reports a hit in a blob that a tag or another ref names directly. Such a blob has
  no path, and the scan dropped its hits, also when the same blob was a committed file, so
  `pre-push` and the history scan let it through. The finding names the blob, and a
  `PRIVACY_ALLOW` path of `^$` does not exempt it
- The words the first adoption found wrong or missing. The guard-rails blocks name the `v*` tag
  that a legacy repository may push, and the public one says when the full ruleset starts.
  `release-meta` and `standard-check` name the right file in two messages. The `dependabot.yaml`
  note of `tools/sync --init` warns against a duplicate entry, and its Checks note no longer
  names a step number. The config template explains `PRIVACY_ALLOW` and `MAX_BLOB_KB`, and the
  PowerShell starter names the privileges it holds on a Windows runner. The pull request checklist
  still asks that no test was skipped, and says that `no-skips` reads bats output only
- The rule pack `base` lets GitHub's support address of every Dependabot sign-off through, so a
  Dependabot pull request, its merge and the history scan no longer fail on it; any other
  address at github.com still hits. The host-name rule no longer reads a last label that goes on
  from `lan`, `local`, `internal`, `home.arpa` or `ts.net` with a hyphen and a letter, such as
  the folder name `x.local-tools-old`, as a host name; real names under those suffixes, also
  with a hyphen and a digit after them, hit as before
- repo-standard is public, so its config says `VISIBILITY=public`, which ends the red `ci` on
  `main`, and its own SECURITY.md and CONTRIBUTING.md carry the public variants of the
  reporting, automated-checks and guard-rails blocks. A test in `tests/source-check.bats` holds
  those blocks to the config, since no sync writes the source's own documents

## [1.0.1] - 2026-11-14

### Fixed

- The verify job of `release.yml` checks out `.githooks/` too: `release-verify` reads the config
  through `conf`, which needs the rule packs, so the check of a published release failed. The
  v1.0.0 release itself is sound. `tests/release-flow.bats` runs the tools of the draft, promote
  and verify jobs in the sparse checkouts that release.yml gives them
- `release-prepare` stages `VERSION` before it rebuilds the MANIFEST in repo-standard, so the
  MANIFEST of a release names its version
- The test job of `ci.yml` fetches the tags, so a suite that checks the repository's release
  state, as `release-meta.bats` does, sees a published release as published

## [1.0.0] - 2026-11-14

### Added

- The git hooks of the standard: `pre-commit`, `pre-merge-commit`, `commit-msg` (which drops only
  what git's cleanup rules drop: the cut line's tail and, in the strip mode, comment lines) and
  `pre-push`, with full-ref branch guards, the tag rules, a staged-blob size guard and the copy
  guard, and `privacy-scan` (`--staged`, `--tracked`, `--message`, `--range`, `--history`) with
  one NUL-stripped stream and one grep per rule (phase 1)
- The denylist loader in `.githooks/lib.sh`: every `privacy.denylist` list (`--type=path`), the
  per-user and per-clone lists, `privacy.requireDenylist` (`--type=bool`), duplicate lists kept
  once, a configured list without a term counted as missing, terms with a fullwidth at sign read
  as `@`, a relative `$PRIVACY_DENYLIST` read from where the command starts, and lists named only
  as `~/...` or "list N of M" (phase 1)
- The rule packs `base`, `disk` (with the `/dev/disk/by-id/` rule) and `vm`, the fullwidth at
  sign read as `@`, and the `PRIVACY_ALLOW` (one kind per line) and `PRIVACY_HISTORY_ACCEPT`
  limits (phase 1)
- `conf`, `standard-check`, `install-tools`, `no-skips`, `tools/manifest`, the canonical block
  bodies in `blocks/`, and the bats suites `hooks.bats`, `privacy-scan.bats`, `conf.bats`,
  `standard-check.bats`, `lint.bats`, `tests/manifest.bats` and `tests/source-check.bats` with
  their `lib.bash` (phase 1)
- `tools/consumer-suite`, which builds a scratch consumer of a public (MIT, tar) or a private
  (no licence, legacy) shape that holds only what the MANIFEST vendors plus a file of its own;
  CI runs the standard's suites in one of each, so a vendored test that needs a file only this
  repository holds, or scans a consumer's own files, fails in CI (phase 1)
- `conf --ci`, which prints what CI runs (runners, stages, image, Windows hook tests, full
  suite, the jobs `all-passed` requires, public, rehearsal) for `$GITHUB_OUTPUT`, and
  `conf --samples`, which prints the realistic values of a pack kind (phase 2)
- `run-stage`, which runs a repository's `ci/<stage>` and then `ci/<stage>.ps1` under Windows
  PowerShell 5.1 from the top of the repository, with the helpers of the standard's tools in
  `bin/lib.bash` (phase 2)
- `pr-text`, which refuses a pull request title that is not a Conventional Commit and runs
  title and body through the hooks' privacy scan, its denylists only through their loader, and
  `pr-title`, which checks the current title and body of a pull request in CI (phase 2)
- `release-meta`, the release checks with the version rules and the `-dev` rule, which checks
  `VERSION`, `CHANGELOG.md` and the tags and tells whether a release is unreleased, pending or
  released, and `changelog-entry`, which checks the lines a pull request adds to `CHANGELOG.md`,
  with the exceptions for a release, a draft fix and Dependabot (phase 2)
- `secret-scan`, which proves with positive controls that gitleaks and the rule packs still find
  something, checks that accepted findings name old commits only, refuses `.gitleaks.toml` and
  ignores inline allow markers, and scans a pull request's or a push's commits, or the whole
  history, reporting counts and rule names only (phase 2)
- The release tools: `release-prepare` writes a release pull request's `VERSION`, `VERSION_COPY`
  files, CHANGELOG section and links and prints its body; `release-build` builds the archive
  twice and compares the builds byte for byte, or writes the image kind's `image.json`;
  `release-draft` drafts a release from the tip of `main` only, never over a published release
  or a tag without one; `release-promote` gives an image's digest its version tag and `latest`;
  and `release-verify` checks a published release without changing anything (phase 2)
- The standard's workflows: `ci` (the `standard` job, the `lint`, `test` and `system` stages,
  `image`, `hooks-windows` and the `all-passed` gate), `secret-scan`, `release` (dry run, checks,
  build, attestation, draft, promote, verify) and `image`, with `actions.allow` and
  `workflows.bats`, which holds them to the pin, permission, token and contract rules (phase 2)
- repo-standard's own `LICENSE` (the MIT text of the standard's repositories),
  `.github/dependabot.yml` with the active `github-actions` entry, the pull request template,
  `.github/standard/README.md`, and `config/private-names`, the private repositories that no
  copy or block may name (phase 2)
- `ci/system`, the Linux stage: the tests of `tools/`, then the standard's suites, lint included,
  in both scratch consumers; and `ci/test.ps1`, a smoke test of the pinned Pester and
  PSScriptAnalyzer (phase 2)
- Tests that no copy and no block names the repository's owner, `LICENSE` aside, and that
  `bats --count` honours `--filter-tags` (phase 2)
- `templates/`, the starters of an adoption: a config that shows every key, `CHANGELOG.md`,
  `CONTRIBUTING.md` and `SECURITY.md` with the markers of their blocks, `tests/helpers.bash`, and
  `ci/` starters for shell, PowerShell, Python and the image kind, each checked by
  `tests/templates.bats` (phase 2)
- `tools/sync`, which writes a published release into a repository's worktree from a clone of
  its tag: it refuses a draft, a mutable release, a clone off the tag, a MANIFEST unlike the
  asset and any text that names a private repository; it writes `.githooks/` first, then the
  copies with their modes and the blocks between their markers, deletes what the release drops,
  and prints the pull request text; `--init` adopts a repository that has its config (phase 2)
- `tools/status`, the read-only daily audit: per repository the standard's version and asset,
  the settings, CI health, direct pushes and private names; with `--clones` the hooks and the
  denylist counts; with `--sweep` a denylist scan of every new commit, pull request text and
  release note in mirrors of its own; once per run the pins' advisories and newer releases, and
  token expiry. It prints one `<repo> <check> ok|warn|FAIL <reason>` line per check, never a
  path or a term, and its `gh` wrapper only reads (phase 2)
- repo-standard's own `CONTRIBUTING.md`, with the workflow, guard-rails and releasing blocks and
  its sections Checks, Test data, Changing the standard and Release contract, and `SECURITY.md`,
  with the reporting and automated-checks blocks and its trust model (phase 2)

### Changed

- `install-tools` prints the folder of its tools every time, so a script can use them in the
  same step, and on Windows installs Pester and PSScriptAnalyzer from their pinned PowerShell
  Gallery packages (phase 2)
- `standard-check` names a `VERSION_COPY` problem by its entry, never by its path, and notes in
  CI when GitHub did not say whether the repository is private (phase 2)
- `standard-check` also holds repo-standard's `templates/` to the private names, since
  `tools/sync --init` copies them into a repository (phase 2)
- `lint.bats` also finds an image without a digest in an `image=` option, and runs actionlint,
  which may report only the `ubuntu-26.04` runner label it does not know yet (phase 2)
- repo-standard's CI runs `test` on Windows: `ci/test` runs the tests of `tools/` and the
  standard's suites in Git Bash, the lint aside, and `ci/system` runs the scratch consumers on
  Linux; the config sets `CI_RUNNER=windows`, `CI_STAGES=test system` and `PS_MODULES` (phase 2)
- `tools/consumer-suite` builds from the tree with `tools/manifest --print`, and gives each
  consumer a `VERSION` and a `CHANGELOG.md`, and the private shape release workflows of its own
  that the general rules accept (phase 2)
- `tests/manifest.bats` lints every shell script that git tracks in `tools/`, `ci/` and
  `tests/`, and leaves the workflow lines out of the MANIFEST self-check, so a Dependabot pull
  request passes; `standard-check` still holds the release pull request to the whole MANIFEST
  (phase 2)

[Unreleased]: https://github.com/Ochsyp/repo-standard/compare/v2.2.2...HEAD
[2.2.2]: https://github.com/Ochsyp/repo-standard/compare/v2.2.1...v2.2.2
[2.2.1]: https://github.com/Ochsyp/repo-standard/compare/v2.2.0...v2.2.1
[2.2.0]: https://github.com/Ochsyp/repo-standard/compare/v2.1.1...v2.2.0
[2.1.1]: https://github.com/Ochsyp/repo-standard/compare/v2.1.0...v2.1.1
[2.1.0]: https://github.com/Ochsyp/repo-standard/compare/v2.0.0...v2.1.0
[2.0.0]: https://github.com/Ochsyp/repo-standard/compare/v1.5.1...v2.0.0
[1.5.1]: https://github.com/Ochsyp/repo-standard/compare/v1.5.0...v1.5.1
[1.5.0]: https://github.com/Ochsyp/repo-standard/compare/v1.4.0...v1.5.0
[1.4.0]: https://github.com/Ochsyp/repo-standard/compare/v1.3.1...v1.4.0
[1.3.1]: https://github.com/Ochsyp/repo-standard/compare/v1.3.0...v1.3.1
[1.3.0]: https://github.com/Ochsyp/repo-standard/compare/v1.2.0...v1.3.0
[1.2.0]: https://github.com/Ochsyp/repo-standard/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/Ochsyp/repo-standard/compare/v1.0.1...v1.1.0
[1.0.1]: https://github.com/Ochsyp/repo-standard/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/Ochsyp/repo-standard/releases/tag/v1.0.0

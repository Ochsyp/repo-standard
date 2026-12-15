# Contributing

repo-standard holds the standard that the owner's repositories share, and one maintainer runs it.
Its own changes follow the rules of every repository of the standard.

<!-- standard:begin workflow -->
## Workflow

Every change reaches `main` through a pull request that the maintainer reviews and merges. This
holds for the maintainer too.

1. Branch from an up-to-date `main`: `phase/<n>-<slug>` for a phase of the plan, or `fix/`,
   `feat/`, `docs/` or `chore/` plus a short slug.
2. Write commit messages and the pull request title as Conventional Commits (`feat:`, `fix:`,
   `docs:`, `chore:`, `ci:`, `test:`, `refactor:`).
3. Add a line under `## [Unreleased]` in `CHANGELOG.md`. Three kinds of pull request add none
   there: a release pull request (`chore/release-X.Y.Z`), which moves the lines into the new
   version; the fix of a draft release (`fix/release-X.Y.Z-<slug>`), whose line goes into that
   version's section; and a Dependabot pull request, whose updates the next release pull request
   sums up.
4. Run the checks in Checks below, and fix what they find.
5. Push the branch and open a pull request against `main`. Before every `gh pr create` and
   `gh pr edit`, run `.github/standard/bin/pr-text` on the title and the body: it refuses
   denylist terms and rule pack hits, and never prints them.
6. Start the next phase only after the pull request is merged.

One pull request holds one phase or one change.

Repository work happens only on a machine with the maintainer's git configuration, never in a
hosted environment such as a codespace or a cloud workspace. Guard rails below says what that
configuration does, and what any other clone of this repository, such as one made from a local
path, needs.

An outside contributor's pull request is reviewed in the browser and through CI. Hooks run from
the checked-out tree with the maintainer's credentials, even during a fetch, so:
- never check out a fork's pull request branch in a clone with the hooks on;
- clone a fork only with `git clone <fork URL>` or `gh repo clone <fork> <folder> --no-upstream`,
  into a scratch folder, and never add a remote for this repository there.
<!-- standard:end workflow -->

<!-- standard:begin guard-rails -->
## Guard rails

GitHub's ruleset on `main` blocks direct pushes, force pushes and its deletion, and the merge
of a pull request whose `all-passed` or `scan` check failed.

The hooks in `.githooks/` guard every commit and push:
- `pre-commit` refuses a commit while `main` or `master` is checked out. It also refuses a changed
  copy of the standard, a staged file above `MAX_BLOB_KB`, and staged content, path names, author
  or committer that hold a denylist term or a rule pack hit. `pre-merge-commit` does the same for
  a merge.
- `commit-msg` refuses such a term or hit in the message.
- `pre-push` refuses a push to `main` or `master`, and a branch or tag name with a term or hit. It
  refuses every tag push except a `v*` tag under `RELEASE_KIND=legacy`. It also refuses a term or
  hit in what the pushed commits bring in, which covers rebase, cherry-pick and `am` too.

The denylists hold names that must never be committed and never leave the maintainer's machine.
The rule packs in `.githooks/rules/` hold the patterns: private addresses, local host names, MAC
addresses, home paths and e-mail addresses, and disk and VM identifiers where the config enables
them. A refusal names the file, the line and the kind of finding, never the value.

The maintainer's git configuration turns the hooks on and loads the denylists for every clone of
this repository's GitHub URL. In any other clone of this repository, such as one made from a local
path, the hooks are off: turn them on once, right after cloning, with
`git config core.hooksPath .githooks`. Without the maintainer's configuration they may find no
denylist there; then they say so and run only the rule packs. Never use `--no-verify`.
<!-- standard:end guard-rails -->

## Checks

- `bats .github/standard/tests/FILE.bats` for a suite of the standard, such as `hooks.bats`, one
  file at a time in Git Bash on Windows, and `bats tests/` for the tests of `tools/`.
- `sh .githooks/privacy-scan --tracked`, `sh tools/manifest --check` and
  `sh .github/standard/bin/standard-check --local`.
- `sh tools/consumer-suite [--shape private] DIR`, then `bats DIR/.github/standard/tests/`: the
  standard's suites must pass in a scratch consumer, of a public or a private shape, that holds
  only what the MANIFEST vendors plus files of its own.
- On Windows, `ci/test.ps1` under Windows PowerShell 5.1: the smoke test of the pinned PowerShell
  modules and the Pester tests of the seal dialog. Run `.github/standard/bin/install-tools pester
  psscriptanalyzer`, put the folder `modules` beside the printed one first on `PSModulePath`, then
  `powershell.exe -NoProfile -File ci/test.ps1`.
- CI: `ci.yml` runs the job `standard` (Linux: every suite of the standard, the lint, the privacy
  packs, the MANIFEST and the pull request checks), the stage `test` (Windows: `ci/test`, the
  suites of the code that runs on Windows, then `ci/test.ps1` as above), the stage `system`
  (Linux: `ci/system`, the consumer check above for each shape, lint included) and
  `hooks-windows`. `secret-scan.yml` runs the secret scan (SECURITY.md, Automated checks).
  `release.yml` also runs the double build of Releasing, step 1, for any pull request that
  touches the release files. CI fails on any skipped test. Locally a test may skip only for a
  missing tool, such as actionlint.

## Test data

Every value in a test is synthetic, and the rule packs in `.githooks/rules/` either never match it
or exempt it in the pack itself:
- addresses in `192.0.2.x`;
- host names under `.invalid`, such as `example.invalid`, and host names whose first label starts
  with `example-`;
- e-mail addresses at `example.com` or under `.invalid`;
- the owner `example-owner` and the denylist term `forbidden-term-example`;
- disk and VM identifiers that start with `5ca1ab1e`, and MAC addresses that start with
  `5c-a1-ab-1e` or lie in `00-00-5E-00-53-xx`;
- blob ids made at run time.

Values that look private are built from fragments at run time, so no file holds one whole. The
config enables the packs `base`, `disk` and `vm`, so every commit here meets all three. It adds
no exemption. Its accepted findings cover only old commits, which hold the made-up disk names of
the disk pack's first tests.

## Adopting a repository

A repository adopts the standard once, in one pull request. `OWNER`, `NAME`, `TAG-CLONE` and
`PATH-TO` stand for the repository's owner and name, the tag clone's folder and a folder of the
maintainer's machine.

1. Add the repository's GitHub URL to the maintainer's git setup (below).
2. Clone the tag into a short temporary folder,
   `git clone --depth 1 --branch vX.Y.Z https://github.com/OWNER/repo-standard.git TAG-CLONE`.
3. On `chore/standard-X.Y.Z` from an up-to-date `main`, write `.github/standard.conf` from
   `TAG-CLONE/templates/standard.conf`, check it with
   `sh TAG-CLONE/.github/standard/bin/conf --check .github/standard.conf`, and commit it alone:
   the hooks read it from `HEAD`, and `--init` refuses a config that is not committed. Then run
   `sh TAG-CLONE/tools/sync --init --to .` from the repository's top.
4. Read sync's notes: the lines that repeat a block, where an appended block goes, the
   `CHANGELOG.md` line, blobs above `MAX_BLOB_KB`, a cooldown in `.github/dependabot.yml`, and
   what `standard-check`, `privacy-scan` and `release-meta` find in what sync staged. sync adds
   the dependabot `github-actions` entry at `open-pull-requests-limit: 0` itself; the
   repository's own entries go below it.
5. Write what only the repository knows:
   - `ci/<stage>` for each stage in `CI_STAGES`, from `templates/ci/<stack>/`; with
     `CI_SYSTEM_ARCH` set to `arm64`, `ci/system` must run on arm64 too, where `install-tools`
     has no lint tools;
   - `tests/helpers.bash` from `templates/tests/helpers.bash`, so the tests source the standard's
     `lib.bash` first;
   - a root `VERSION` (`X.Y.Z` or `X.Y.Z-dev`; `VERSION_COPY` keeps other copies equal), and
     `CHANGELOG.md` in the form of `templates/CHANGELOG.md` with sync's line under `### Changed`;
   - the sections of `CONTRIBUTING.md` and `SECURITY.md` around the blocks, in the order of the
     starters `templates/CONTRIBUTING.md` and `templates/SECURITY.md`, and the README's text about
     the repository's CI.
6. Delete what the standard replaces:
   - files in `.githooks/`, `.github/standard/` and `.github/workflows/` that the MANIFEST does not
     list, an old `tests.yml` among them, and `.gitleaks.toml`;
   - the repository's own tests of an older privacy scan;
   - lines of `.gitattributes` and `.editorconfig` that repeat a block.
7. Test values come from the synthetic ranges of Test data above, which the repository's own
   `CONTRIBUTING.md`, Test data, lists as its starter asks. A real value is replaced, never
   accepted.
8. Run until clean: `sh .github/standard/bin/standard-check --local`,
   `sh .githooks/privacy-scan --tracked`, `git tag -l 'v*' | bash .github/standard/bin/release-meta
   check`, and the repository's own tests. Then commit, push and open the pull request; CI must
   pass.
9. After the merge, the maintainer applies the GitHub settings that `tools/status` checks, one
   `gh` line each:
   - `gh api --method PATCH repos/OWNER/NAME -F allow_squash_merge=true -F allow_merge_commit=false
     -F allow_rebase_merge=false -f squash_merge_commit_title=PR_TITLE -f
     squash_merge_commit_message=COMMIT_MESSAGES -F delete_branch_on_merge=true -F
     allow_auto_merge=false`
   - `gh api --method PUT repos/OWNER/NAME/actions/permissions/workflow -f
     default_workflow_permissions=read -F can_approve_pull_request_reviews=false`
   - `gh api --method PUT repos/OWNER/NAME/immutable-releases`
   - `gh api --method PUT repos/OWNER/NAME/vulnerability-alerts`
   - `gh api --method PUT repos/OWNER/NAME/automated-security-fixes`
   - `gh api --method PUT repos/OWNER/NAME/actions/permissions -F enabled=true -f
     allowed_actions=selected -F sha_pinning_required=true`
   - `gh api --method PUT repos/OWNER/NAME/actions/permissions/selected-actions --input
     TAG-CLONE/templates/github/selected-actions.json`
   - a public repository only: `gh api --method PATCH repos/OWNER/NAME -f
     'security_and_analysis[secret_scanning][status]=enabled' -f
     'security_and_analysis[secret_scanning_push_protection][status]=enabled'`
   - a public repository only: `gh api --method POST repos/OWNER/NAME/rulesets --input
     TAG-CLONE/templates/github/ruleset.json`
   - a ruleset that exists already, here or in step 10, takes PUT on its ID instead of POST:
     `gh api --method PUT repos/OWNER/NAME/rulesets/ID --input FILE`, with the same FILE. `gh api
     repos/OWNER/NAME/rulesets` lists the rulesets and their IDs.
10. A repository that seals does so in this order: the repository is public (`conf` refuses
    `SEAL=yes` otherwise); the tag ruleset, `gh api --method POST repos/OWNER/NAME/rulesets
    --input TAG-CLONE/templates/github/seal-ruleset.json`; then `SEAL=yes` in a
    `chore/standard-X.Y.Z` pull request.
11. `tools/status` reads the repository, with `--clones NAME=CLONE` for the maintainer's clone;
    every line should say `ok`. Delete the tag clone.

### The maintainer's git setup

The settings that Workflow and Guard rails above rely on sit in one file on the maintainer's
machine, never in a repository:

```
[core]
    hooksPath = .githooks
[privacy]
    requireDenylist = true
    denylist = PATH-TO/denylist
```

The denylist is a file of fixed terms, one per line, that never leaves the machine. The global
configuration loads the included file for each repository of the standard, with one line for
each form of its GitHub URL:

```
[includeIf "hasconfig:remote.*.url:https://github.com/OWNER/NAME.git"]
    path = PATH-TO/standard.gitconfig
[includeIf "hasconfig:remote.*.url:https://github.com/OWNER/NAME"]
    path = PATH-TO/standard.gitconfig
[includeIf "hasconfig:remote.*.url:git@github.com:OWNER/NAME.git"]
    path = PATH-TO/standard.gitconfig
[includeIf "hasconfig:remote.*.url:git@github.com:OWNER/NAME"]
    path = PATH-TO/standard.gitconfig
```

`git config --global 'includeIf.hasconfig:remote.*.url:https://github.com/OWNER/NAME.git.path'
PATH-TO/standard.gitconfig` writes the first; the other three follow the same way.
`tools/status --clones` checks each clone: the hooks on, `privacy.requireDenylist` on, the
includeIf lines, and the number of denylist terms.

## Changing the standard

1. A change brings the tests that prove it and the MANIFEST rebuilt with `sh tools/manifest`.
   It also rewrites the blocks in this repository's own documents from `blocks/`; stage what it
   names.
2. No copy names the owner; CI checks it.
3. Changes collect on `main` until the next release (Releasing below). PATCH: fixes, pins and
   new pack rules. MINOR: new optional keys or features. MAJOR: a repository must change a file
   of its own.
4. After the owner publishes a release, each repository syncs when its owner next works on it:
   `tools/sync`, run from a clone of the published tag, writes it into a worktree on
   `chore/standard-X.Y.Z`.

<!-- standard:begin releasing -->
## Releasing

GitHub Actions builds each release, and only the maintainer publishes it, in the browser.

1. `.github/standard/bin/release-prepare` writes the release pull request `chore/release-X.Y.Z`:
   `VERSION`, the `VERSION_COPY` files, and the `CHANGELOG.md` section with its links. Its body
   names the dependency updates since the last release. CI checks the version, the date and the
   links. For a zip, tar or stack release, the `release` workflow builds it twice and compares
   the builds.
2. The maintainer reviews and squash-merges it. The push to `main` that changes `VERSION` runs
   the `release` workflow: the checks of `ci` on that commit, the build, an attestation in the
   public repositories, and a draft release `vX.Y.Z` of that commit.
3. The maintainer checks the draft (notes, assets, target commit, image digest). For a zip, tar
   or stack release, `.github/standard/bin/release-build --compare DIR` at the target commit checks
   the draft's assets in `DIR`, from `gh release download`, against a local build, file by file.
   Then the maintainer clicks **Publish release**. GitHub creates the tag and the immutable
   release. The `verify` job then checks the published release, and the maintainer looks for it
   to pass.
4. To fix a draft, merge a pull request from `fix/release-X.Y.Z-<slug>`; its `CHANGELOG.md` line
   goes into `## [X.Y.Z]`. Then run the `release` workflow on `main` (Actions, release, Run
   workflow). Merge nothing else until the draft is published: CI says so on every pull request
   while a release waits.
5. Never delete a published release. Tick **Set as a pre-release** on a bad one instead, so that
   clients and updaters ignore it, and ship X.Y.Z+1. For a container image, the tick also moves
   `latest` back.

No one creates a release tag by hand, and no script or automation publishes a release, or edits
or deletes a published one.
<!-- standard:end releasing -->

## Release contract

A release `vX.Y.Z` holds:
- `repo-standard-X.Y.Z.tar.gz`, the tree at the tag without `.editorconfig`, `.gitattributes`
  and `CONTRIBUTING.md`, which `.gitattributes` keeps out of archives, and with the manifest
  `repo-standard-release.json` added;
- the `MANIFEST` asset, byte for byte the `.github/standard/MANIFEST` of the tag;
- the seal tool's `release-seal`, `release-seal-askpass` and `release-seal.ps1`, each byte for
  byte its file in `tools/` of the archive;
- `SHA256SUMS`.

`tools/sync` takes a release only when it is published and immutable and its MANIFEST equals the
release's `MANIFEST` asset. `tools/status` compares each repository's MANIFEST with that asset.

The seal tool runs on the maintainer's PC. On Linux it needs bash, git, ssh-keygen, a logged-in
`gh` and KDE's `ksshaskpass`, which asks for the passphrase in the desktop session. On Windows it
needs Git for Windows (bash, git, ssh-keygen) and a logged-in `gh`, and asks in its own dialog.
The maintainer installs or updates it only from a published, immutable release:

1. `gh release download vX.Y.Z -R OWNER/repo-standard --pattern 'release-seal*' --dir FOLDER`,
   into a folder of its own outside every git work tree.
2. `gh release verify-asset vX.Y.Z FOLDER/FILE -R OWNER/repo-standard` for each of the three
   files; any failure stops the install.
3. `FOLDER/config` with the lines `SIGNING_KEY=` the offline key's private file and
   `ALLOWED_SIGNERS=` the allowed signers file that the hosts trust, principal `maintainer`.
4. On Linux, `chmod +x FOLDER/release-seal FOLDER/release-seal-askpass`; the tool then runs from
   a terminal, with no shortcut. On Windows, a shortcut "Seal NAME release" per repository
   with `SEAL=yes`, beside the three files, with the target
   `powershell.exe -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File
   "FOLDER\release-seal.ps1" -Repo OWNER/NAME`.

The tool keeps its mirrors in `FOLDER/mirrors/`, and its seal tag is `seal/vX.Y.Z`. SECURITY.md,
Known exposure, says what it does and never does.

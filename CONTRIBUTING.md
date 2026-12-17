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
   there:

   | Pull request | Where its change is listed |
   |---|---|
   | a release, `chore/release-X.Y.Z` | it moves the lines into the new version |
   | the fix of a draft release, `fix/release-X.Y.Z-<slug>` | its line goes into that version's section |
   | a Dependabot update | the next release pull request sums it up |

4. Run the checks in Checks below, and fix what they find.
5. Push the branch and open a pull request against `main`. Before every `gh pr create` and
   `gh pr edit`, run `.github/standard/bin/pr-text` on the title and the body. It refuses
   denylist terms and rule pack hits, and never prints them.
6. Start the next phase only after the pull request is merged.

One pull request holds one phase or one change.

The maintainer works on this repository only on a machine with the maintainer's git
configuration, never in a hosted environment such as a codespace or a cloud workspace. Guard rails
below says what that configuration does, and what any other clone of this repository needs, such
as one made from a local path.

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

The hooks in `.githooks/` guard every commit and push. They refuse:

- **`pre-commit`**, and `pre-merge-commit` for a merge:
  - a commit while `main` or `master` is checked out;
  - a changed copy of the standard, or a staged file above `MAX_BLOB_KB`;
  - staged content, path names, author or committer that hold a denylist term or a rule pack hit.
- **`commit-msg`:** such a term or hit in the message.
- **`pre-push`:**
  - a push to `main` or `master`;
  - every tag push except a `v*` tag under `RELEASE_KIND=legacy`;
  - a branch or tag name with a term or hit;
  - a term or hit in what the pushed commits bring in, which covers rebase, cherry-pick and `am`
    too;
  - a line that the branch adds to `CHANGELOG.md` in a form CI would refuse. A branch without its
    line still goes through, and CI asks for it;
  - under `DOC_CHECK=fail`, a `doc-check` finding that the pushed branch brings;
  - what this repository's own `ci/pre-push` refuses, where there is one.

Two sources say what is private:

- **The denylists** hold names that must never be committed. They never leave the maintainer's
  machine.
- **The rule packs** in `.githooks/rules/` hold patterns: private addresses, local host names,
  MAC addresses, home paths and e-mail addresses. Disk and VM identifiers count where the config
  turns on their packs.

A refusal names the file, the line and the kind of finding, never the value.

The maintainer's git configuration turns the hooks on and loads the denylists for every clone of
this repository's GitHub URL. In any other clone of this repository, such as one made from a
local path, the hooks are off. Turn them on once, right after cloning:

```sh
git config core.hooksPath .githooks
```

Without the maintainer's configuration they may find no denylist; then they say so and run only
the rule packs. Never use `--no-verify`.
<!-- standard:end guard-rails -->

## Checks

Run these before you open a pull request, and fix what they find:

| Command | What it checks |
|---|---|
| `bats .github/standard/tests/FILE.bats` | a suite of the standard, such as `hooks.bats`; in Git Bash on Windows, one file at a time |
| `bats tests/` | the tests of `tools/` |
| `sh .githooks/privacy-scan --tracked` | the tracked files, against the rule packs and the denylists |
| `sh tools/manifest --check` | the `MANIFEST`, against one rebuilt from the index |
| `sh .github/standard/bin/standard-check --local` | the rules of `.github/standard/README.md`, Rules |
| `sh tools/consumer-suite [--shape private] DIR`, then `bats DIR/.github/standard/tests/` | the standard's suites, in a scratch consumer that holds only what the `MANIFEST` vendors plus files of its own, of a public or a private shape |

On Windows, `ci/test.ps1` runs under Windows PowerShell 5.1: the smoke test of the pinned
PowerShell modules and the Pester tests of the seal dialog.

1. Run `.github/standard/bin/install-tools pester psscriptanalyzer`.
2. Put the folder `modules` beside the printed one first on `PSModulePath`.
3. Run `powershell.exe -NoProfile -File ci/test.ps1`.

CI runs these jobs:

| Job | Runs on | What it runs |
|---|---|---|
| `standard` in `ci.yml` | Linux | every suite of the standard, the lint, the privacy packs, the `MANIFEST`, the document check and the pull request checks |
| stage `test` in `ci.yml` | Windows | `ci/test`, the suites of the code that runs on Windows, then `ci/test.ps1` as above |
| stage `system` in `ci.yml` | Linux, amd64 and arm64 | `ci/system`: the tests of `tools/`. On amd64 also the consumer check above for each shape, lint included; on arm64 no lint tools, and a container that must report arm64 |
| `hooks-windows` in `ci.yml` | Windows | the hook tests, in Git Bash |
| stage `lint` and job `image` in `ci.yml` | Linux | `ci/lint` and the container image; off here, under `CI_STAGES` and `RELEASE_KIND=tar` |
| `all-passed` in `ci.yml` | Linux | passes when every job above passed or was off; the rulesets require it and `scan` |
| `scan` in `secret-scan.yml` | Linux | the secret scan (SECURITY.md, Automated checks) |
| `dry-run` in `release.yml` | Linux | the dry run of Releasing, step 1 |

CI fails on any skipped test. Locally a test may skip only for a missing tool, such as actionlint.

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

A repository adopts the standard once, in one pull request. In the commands, `OWNER` and `NAME`
stand for the repository's owner and name, and `TAG-CLONE` for the folder of the tag clone.

1. Add the repository's GitHub URL to the git setup of `docs/maintainer.md`.
2. Clone the tag into a short temporary folder:

   ```sh
   git clone --depth 1 --branch vX.Y.Z https://github.com/OWNER/repo-standard.git TAG-CLONE
   ```

3. Make a branch `chore/standard-X.Y.Z` from an up-to-date `main`; sync makes no branch. On it,
   write `.github/standard.conf` from `TAG-CLONE/templates/standard.conf`. Check it with
   `sh TAG-CLONE/.github/standard/bin/conf --check .github/standard.conf`, and commit it alone:
   the hooks read it from `HEAD`, and `--init` refuses a config that is not committed. Then run
   `sh TAG-CLONE/tools/sync --init --to .` from the repository's top.
4. Read sync's notes. They name:
   - the lines that repeat a block, and where an appended block goes;
   - the `CHANGELOG.md` line;
   - blobs above `MAX_BLOB_KB`, and a cooldown in `.github/dependabot.yml`;
   - what `standard-check`, `privacy-scan` and `release-meta` find in what sync staged.

   sync adds the dependabot `github-actions` entry at `open-pull-requests-limit: 0` itself; the
   repository's own entries go below it.
5. Write what only the repository knows:
   - `ci/<stage>` for each stage in `CI_STAGES`, from `templates/ci/<stack>/`. `ci/system` must
     work on each architecture in `CI_SYSTEM_ARCH`, on arm64 without the lint tools
     (`.github/standard/README.md`, The config).
   - For a zip, tar or stack release, the repository's own `ci/release-build`, if it has one,
     packs `VERSION` (`.github/standard/README.md`, The changelog and releases).
   - `tests/helpers.bash` from `templates/tests/helpers.bash`, so the tests source the standard's
     `lib.bash` first.
   - A root `VERSION`, `X.Y.Z` or `X.Y.Z-dev`; `VERSION_COPY` keeps other copies equal.
   - `CHANGELOG.md` in the form of `templates/CHANGELOG.md`, with sync's line under `### Changed`.
   - The sections of `CONTRIBUTING.md` and `SECURITY.md` around the blocks, in the order of the
     starters `templates/CONTRIBUTING.md` and `templates/SECURITY.md`.
   - The README's text about the repository's CI.
6. Delete what the standard replaces:
   - files in `.githooks/`, `.github/standard/` and `.github/workflows/` that the MANIFEST does not
     list, an old `tests.yml` among them, and `.gitleaks.toml`;
   - the repository's own tests of an older privacy scan;
   - lines of `.gitattributes` and `.editorconfig` that repeat a block.
7. Test values come from the synthetic ranges of Test data above, which the repository's own
   `CONTRIBUTING.md`, Test data, lists as its starter asks. A real value is replaced, never
   accepted.
8. Run these until they are clean, with the repository's own tests:

   ```sh
   sh .github/standard/bin/standard-check --local &&
     sh .githooks/privacy-scan --tracked &&
     git tag -l 'v*' | bash .github/standard/bin/release-meta check
   ```

   Then commit, push and open the pull request; CI must pass.
9. After the merge, the maintainer applies the GitHub settings that `tools/status` checks, one
   `gh` command each:

   ```sh
   gh api --method PATCH repos/OWNER/NAME -F allow_squash_merge=true -F allow_merge_commit=false \
     -F allow_rebase_merge=false -f squash_merge_commit_title=PR_TITLE \
     -f squash_merge_commit_message=COMMIT_MESSAGES -F delete_branch_on_merge=true \
     -F allow_auto_merge=false
   gh api --method PUT repos/OWNER/NAME/actions/permissions/workflow \
     -f default_workflow_permissions=read -F can_approve_pull_request_reviews=false
   gh api --method PUT repos/OWNER/NAME/immutable-releases
   gh api --method PUT repos/OWNER/NAME/vulnerability-alerts
   gh api --method PUT repos/OWNER/NAME/automated-security-fixes
   gh api --method PUT repos/OWNER/NAME/actions/permissions -F enabled=true \
     -f allowed_actions=selected -F sha_pinning_required=true
   gh api --method PUT repos/OWNER/NAME/actions/permissions/selected-actions \
     --input TAG-CLONE/templates/github/selected-actions.json
   ```

   A public repository also gets these three settings and the ruleset:

   ```sh
   gh api --method PATCH repos/OWNER/NAME \
     -f 'security_and_analysis[secret_scanning][status]=enabled' \
     -f 'security_and_analysis[secret_scanning_push_protection][status]=enabled'
   gh api --method PUT repos/OWNER/NAME/private-vulnerability-reporting
   gh api --method POST repos/OWNER/NAME/rulesets --input TAG-CLONE/templates/github/ruleset.json
   ```

   A ruleset that exists already, here or in step 10, takes PUT on its ID instead of POST, with
   the same FILE. `gh api repos/OWNER/NAME/rulesets` lists the rulesets and their IDs.

   ```sh
   gh api --method PUT repos/OWNER/NAME/rulesets/ID --input FILE
   ```

10. A repository that seals does so in this order:
    1. The repository is public, with a `RELEASE_KIND` other than `legacy`; `conf` refuses
       `SEAL=yes` otherwise.
    2. The maintainer adds the tag ruleset:
       `gh api --method POST repos/OWNER/NAME/rulesets --input TAG-CLONE/templates/github/seal-ruleset.json`.
    3. On a branch `chore/standard-X.Y.Z`, the maintainer sets `SEAL=yes` and gives `SECURITY.md`
       the empty markers of the block `sealed-releases`. A sync then writes the seal blocks, and
       all three go into one commit: pre-commit refuses the config without its blocks.
11. `tools/status` reads the repository, with `--clones NAME=CLONE` for the maintainer's clone;
    every line should say `ok`. Delete the tag clone.

## Changing the standard

1. A change brings the tests that prove it, and the MANIFEST rebuilt with `sh tools/manifest`.
   The tool reads the index, so stage the change first. It also rewrites the blocks in this
   repository's own documents from `blocks/`; stage what it names.
2. No copy names the owner, except `LICENSE`; CI checks it. The copies are the source here, so
   under `ROLE=source` pre-commit and rule 7 let them change; rule 9 holds the `MANIFEST`.
3. Changes collect on `main` until the next release (Releasing below). The kind of change sets
   the part of the version that rises:

   | Part | Change |
   |---|---|
   | PATCH | fixes, pins and new pack rules |
   | MINOR | new optional keys or features |
   | MAJOR | a repository must change a file of its own |

4. After a release, each repository takes it by a sync (README.md, Use it).

<!-- standard:begin releasing -->
## Releasing

GitHub Actions builds each release, and only the maintainer publishes it, in the browser.

```mermaid
flowchart TD
  A["Pull request chore/release-X.Y.Z<br>with release-prepare's changes"] --> B["Maintainer reviews<br>and squash-merges it"]
  B --> C["release workflow: checks, build,<br>draft release vX.Y.Z"]
  C --> D{"Is the draft right?"}
  D -->|no| E["Fix pull request<br>fix/release-X.Y.Z-slug, rerun"]
  E --> C
  D -->|yes| F["Maintainer publishes it;<br>GitHub creates the tag"]
  F --> G["verify job checks<br>the published release"]
```

1. On a branch `chore/release-X.Y.Z` from an up-to-date `main`, run
   `.github/standard/bin/release-prepare X.Y.Z`. It writes `VERSION`, the `VERSION_COPY` files
   and the `CHANGELOG.md` section with its links. It prints the pull request's body, which names
   the dependency updates since the last release. Commit, push and open the pull request with
   that body. CI checks the version, the date and the links.

   For a zip, tar or stack release, the dry run of the `release` workflow builds it twice and
   compares the builds. It runs on every pull request that touches the release files:
   `VERSION`, `.gitattributes`, the config, the `release` and `image` workflows,
   `.github/standard/bin/release-*`, the `lib.bash` and `conf` they use, or `ci/release-*`.
2. The maintainer reviews and squash-merges it. The push to `main` that changes `VERSION` runs
   the `release` workflow on that commit:
   - the checks of `ci`;
   - the build;
   - an attestation, in a public repository;
   - a draft release `vX.Y.Z` of that commit.
3. The maintainer checks the draft: notes, assets, target commit, image digest. For a zip, tar or
   stack release, `gh release download` puts the draft's assets into a folder `DIR`. Then
   `.github/standard/bin/release-build --compare DIR`, run at the target commit, compares them
   with a local build, file by file. Then the maintainer clicks **Publish release**, and GitHub
   creates the tag and the immutable release. The `verify` job then checks the published release,
   and the maintainer looks for it to pass.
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

- `repo-standard-X.Y.Z.tar.gz`: the tree at the tag with the manifest `repo-standard-release.json`
  added. `.gitattributes` keeps `.editorconfig`, `.gitattributes` and `CONTRIBUTING.md` out of
  it;
- the `MANIFEST` asset, byte for byte the `.github/standard/MANIFEST` of the tag;
- the seal tool's `release-seal`, `release-seal-askpass` and `release-seal.ps1`, each byte for
  byte its file in `tools/` of the archive;
- `SHA256SUMS`.

`tools/sync` takes a release only when it is published and immutable, GitHub's tag names the
clone's commit, and its MANIFEST equals the release's `MANIFEST` asset. `tools/status` compares
each repository's MANIFEST with that asset.

`docs/maintainer.md`, The seal tool, says how the maintainer installs and updates the seal tool.


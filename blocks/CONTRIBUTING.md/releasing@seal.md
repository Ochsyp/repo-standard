## Releasing

GitHub Actions builds each release, and only the maintainer publishes it, in the browser, then
seals it. `SECURITY.md`, Sealed releases, says what the seal is for.

```mermaid
flowchart TD
  A["Pull request chore/release-X.Y.Z<br>with release-prepare's changes"] --> B["Maintainer reviews<br>and squash-merges it"]
  B --> C["release workflow: checks, build,<br>draft release vX.Y.Z"]
  C --> D{"Is the draft right?"}
  D -->|no| E["Fix pull request<br>fix/release-X.Y.Z-slug, rerun"]
  E --> C
  D -->|yes| F["Maintainer publishes it;<br>GitHub creates the tag"]
  F --> G["verify job checks<br>the published release"]
  G --> H["Maintainer seals it:<br>tag seal/vX.Y.Z"]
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
4. Then the maintainer seals the release with the seal tool, from its install folder. The tool
   comes from a published release of repo-standard, never from a clone:
   - On Linux, in a terminal of the desktop session, run
     `./release-seal check --repo OWNER/NAME --version X.Y.Z`. Read what it prints: each check
     the tool ran, the release's commit and pull request, and the commits since the last seal.
     Then run the same line with `seal` in place of `check`, and type the passphrase of the
     offline signing key into the tool's passphrase prompt.
   - On Windows, double-click this repository's seal shortcut and check the same in the dialog.
     Click **Seal** and type the passphrase there.

   The tool pushes the annotated, SSH-signed tag `seal/vX.Y.Z` on the release's commit, from a
   mirror of its own; `pre-push` refuses `refs/tags/seal/*` from every clone.
5. To fix a draft, merge a pull request from `fix/release-X.Y.Z-<slug>`; its `CHANGELOG.md` line
   goes into `## [X.Y.Z]`. Then run the `release` workflow on `main` (Actions, release, Run
   workflow). Merge nothing else until the draft is published: CI says so on every pull request
   while a release waits.
6. Never delete a published release, and never move or delete a seal: a host stops on a seal
   that moved.
   - A tag ruleset enforces it: target tags, `refs/tags/seal/*`, the rules deletion and update,
     no bypass. It leaves creating a seal open. The maintainer sets it once, when the repository
     starts to seal.
   - To stop a release before its seal, leave it unsealed and tick **Set as a pre-release**, so
     the maintainer's regular audit stops asking for its seal. Then ship X.Y.Z+1.
   - To stop a sealed release, use the hold that the Release contract names, and ship X.Y.Z+1.
   - For a container image, the pre-release tick also moves `latest` back.

No one creates a release tag or a seal by hand, and no script or automation publishes a release,
or edits or deletes a published one.

# Security

repo-standard is public, and one maintainer runs it. Its files run in every repository of the
standard: the hooks on the maintainer's machine, the tools and workflows in GitHub Actions.

<!-- standard:begin reporting -->
## Reporting a vulnerability

Report a vulnerability through GitHub's private vulnerability reporting: the **Security** tab,
then **Report a vulnerability**. Do not open a public issue.
<!-- standard:end reporting -->

## Trust model

The standard trusts GitHub, the actions of `.github/standard/actions.allow` pinned by commit, and
the tools that `install-tools` checks by version and SHA-256, bats by its tag's commit. It also
trusts the container images that CI pulls by digest, from Docker Hub or AWS's public mirror of it.
A repository takes a release of the standard only on the terms of CONTRIBUTING.md, Release
contract.

## Known exposure

A change here reaches every repository at its next sync. The maintainer's review of each pull
request here and of each sync pull request is the gate. Only the maintainer publishes a release,
in the browser.

The seal tool is code from this repository that runs with the offline release key. A stolen
token of the maintainer's account could offer a changed tool. The first installation by hand and
the tool's own update, in `docs/maintainer.md`, The seal tool, check it before it lies where the
tool runs:
- Verifying a file proves that it is an asset of a release here and that the release workflow
  built it on `main`. A release made by hand fails.
- `tools/status`, and the update, report a commit that reached `main` without a pull request.
- A change merged through a pull request with the maintainer's own account passes both. Only
  reading the change of the three files catches it. The update prints it with a code and
  installs only with that code; a first installation trusts the release.

The tool itself:
- asks the key's passphrase only in the prompt of `release-seal-askpass` (`ksshaskpass` on Linux,
  its own dialog on Windows), never in one the desktop session sets, with no ssh agent. Only
  `RELEASE_SEAL_ASKPASS`, set for one run, names another program; the tests use it;
- fetches the repository it seals into mirrors of its own, where no hook runs and no file of a
  repository is run;
- verifies each new seal for `maintainer` against the hosts' allowed signers before the push;
- pushes that one tag to that repository, never with force, so it cannot move a seal.

## Network

The hooks make no connection. CI downloads the tools, actions and images that Trust model names.
`tools/sync`, `tools/status` and the seal tool read GitHub with `gh`, GET only. With `--sweep`,
`tools/status` also clones and fetches mirrors of the repositories. The seal tool also fetches
and pushes, as Known exposure says.

## Data that stays private

The denylists stay on the maintainer's machine. The hooks and the tools print places, counts and
kinds, never a term or a matched value.

<!-- standard:begin automated-checks -->
## Automated checks

- **Secret scan.** The `secret-scan` workflow runs gitleaks and this repository's rule packs over
  the commits of each pull request and each push to `main`. It scans the whole history every
  Monday and when run by hand.
  - Gitleaks (MIT) is pinned by version and SHA-256, and always runs with its default rules.
  - Positive controls run first, so a scanner that finds nothing fails.
  - Findings are redacted.
  - GitHub's secret scanning and push protection are on as well.
  - GitHub turns the Monday run off after 60 days without activity in this repository; the
    maintainer's audit, below, reports it.
- **Hooks.** The hooks in `.githooks/` check every commit and push on the maintainer's machine.
  They check content, path names, messages, ref names and identities against the rule packs and
  a denylist that never leaves that machine.
- **Audit.** The maintainer regularly audits every repository of the standard on GitHub, and
  checks what reached it, pull request texts and release notes included.
- **CI and releases.** The `ci` workflow runs the tests and checks the standard's copies, the
  privacy rules over the tree, the version, the changelog and the pull request. The `release`
  workflow builds, attests and drafts each release, and verifies it once it is published.
- **Dependencies.** Dependabot watches the ecosystems in `.github/dependabot.yml`, with security
  updates on.

If a secret is ever committed, rotate it first, then remove it from the history.
<!-- standard:end automated-checks -->

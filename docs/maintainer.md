# The maintainer's machine

What the maintainer sets up once, on the machine where the repositories of the standard are
worked on. None of it sits in a repository.

- [Git setup](#git-setup): the hooks, the denylists, and the lines that load them for each
  repository.
- [The seal tool](#the-seal-tool): what it needs, and how to install or update it.

## Git setup

The settings that CONTRIBUTING.md, Workflow and Guard rails, rely on sit in one file on the
maintainer's machine, never in a repository. `PATH-TO` stands for a folder of that machine,
`OWNER` for the GitHub account that owns the repositories, and `NAME` for one repository.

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

This command writes the first; the other three follow the same way:

```sh
git config --global 'includeIf.hasconfig:remote.*.url:https://github.com/OWNER/NAME.git.path' \
  PATH-TO/standard.gitconfig
```

`tools/status --clones` checks each clone: the hooks on, `privacy.requireDenylist` on, at least
one includeIf line for the repository, and the number of denylist terms.

## The seal tool

The seal tool seals the releases of the repositories with `SEAL=yes`. A seal is a signed tag
`seal/vX.Y.Z`; the maintainer's hosts install only a release that has one. Step 4 of Releasing,
in the CONTRIBUTING.md of such a repository, says how to seal. The tool runs on the maintainer's
PC:

| | Linux | Windows |
|---|---|---|
| Needs | bash, git, ssh-keygen, a logged-in `gh` and KDE's `ksshaskpass` | Git for Windows (bash, git, ssh-keygen) and a logged-in `gh` |
| Asks for the passphrase | in KDE's prompt, in the desktop session | in its own dialog |
| Starts | from a terminal, with no shortcut | from a shortcut per repository |

The maintainer installs or updates it only from a published, immutable release, and checks
every file before it lies where the tool runs. Until step 5, an installed tool stays as it is
and keeps working. `FOLDER` stands for the tool's own folder, outside every git work tree:

1. Download the three files into a new, empty folder. On Linux, make the two shell files
   executable there:

   ```sh
   NEW=$(mktemp -d)
   gh release download vX.Y.Z -R OWNER/repo-standard --pattern 'release-seal*' --dir "$NEW"
   chmod +x "$NEW/release-seal" "$NEW/release-seal-askpass"
   ```

2. Verify each of the three files, with `FILE` for its name. Any failure stops the install:

   ```sh
   gh release verify-asset vX.Y.Z "$NEW/FILE" -R OWNER/repo-standard
   gh attestation verify "$NEW/FILE" -R OWNER/repo-standard --deny-self-hosted-runners \
     --signer-workflow OWNER/repo-standard/.github/workflows/release.yml --source-ref refs/heads/main
   ```

   The first proves the file is an asset of that release. The second proves that the release
   workflow built it on `main`, so a release made by hand fails.
3. In a clone of repo-standard, up to date on `main`, audit repo-standard itself. Every line
   must say `ok`; `history` names any commit that reached `main` without a pull request. A warn
   that a run has not ended yet means: wait, and run it again:

   ```sh
   tools/status --checks history,health repo-standard
   ```

4. For an update, read the change of each file. This is the only check against a change merged
   with the maintainer's own account (SECURITY.md, Known exposure). A first installation has no
   older file to compare, so it trusts the release:

   ```sh
   git diff --no-index FOLDER/FILE "$NEW/FILE"
   ```

5. Only then move the three files into `FOLDER`, over the old ones. On Windows, close the seal
   dialog first:

   ```sh
   mkdir -p FOLDER
   mv "$NEW/release-seal" "$NEW/release-seal-askpass" "$NEW/release-seal.ps1" FOLDER/
   rmdir "$NEW"
   ```

A first installation also needs:

- `FOLDER/config` with two lines: `SIGNING_KEY=` the offline key's private file, and
  `ALLOWED_SIGNERS=` the allowed signers file that the hosts trust, principal `maintainer`.
- On Windows, a shortcut "Seal NAME release" per repository with `SEAL=yes`, beside the three
  files, with this target:

  ```
  powershell.exe -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File "FOLDER\release-seal.ps1" -Repo OWNER/NAME
  ```

The tool keeps its mirrors in `FOLDER/mirrors/`. SECURITY.md, Known exposure, says what it does
and never does.

A seal run that is interrupted during the push may still have reached GitHub. The mirror holds
a seal only once GitHub has it, so run `versions` again: `sealed` means the seal is on GitHub,
verified before the push, and stays. `unsealed` means nothing was pushed; seal again.

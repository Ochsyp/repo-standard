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

The maintainer installs or updates it only from a published, immutable release. `FOLDER` stands
for the tool's own folder, outside every git work tree:

1. Download the three files into `FOLDER`. For an update, add `--clobber`, which replaces the
   files already there:

   ```sh
   gh release download vX.Y.Z -R OWNER/repo-standard --pattern 'release-seal*' --dir FOLDER
   ```

2. Verify each of the three files, with `FILE` for its name; any failure stops the install:

   ```sh
   gh release verify-asset vX.Y.Z FOLDER/FILE -R OWNER/repo-standard
   ```

3. Write `FOLDER/config` with two lines: `SIGNING_KEY=` the offline key's private file, and
   `ALLOWED_SIGNERS=` the allowed signers file that the hosts trust, principal `maintainer`.
4. On Linux, run `chmod +x FOLDER/release-seal FOLDER/release-seal-askpass`. On Windows, make a
   shortcut "Seal NAME release" per repository with `SEAL=yes`, beside the three files, with this
   target:

   ```
   powershell.exe -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File "FOLDER\release-seal.ps1" -Repo OWNER/NAME
   ```

The tool keeps its mirrors in `FOLDER/mirrors/`. SECURITY.md, Known exposure, says what it does
and never does.

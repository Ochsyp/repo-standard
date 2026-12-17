# The maintainer's machine

What the maintainer sets up once, on the machine where the repositories of the standard are
worked on. None of it sits in a repository.

- [Git setup](#git-setup): the hooks, the denylists, and the lines that load them for each
  repository.
- [The seal tool](#the-seal-tool): what it needs, and how to install and update it.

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
| Needs | bash, git, ssh-keygen, a logged-in `gh` and `ksshaskpass` | Git for Windows (bash, git, ssh-keygen) and a logged-in `gh` |
| Asks for the passphrase | in `ksshaskpass`, in the desktop session | in its own dialog |
| Starts | from a terminal, with no shortcut | from a shortcut per repository |

The tool comes only from a published, immutable release, and every file is checked before it
lies where the tool runs. `FOLDER` stands for the tool's own folder, outside every git work tree.

### First installation

The first installation is by hand. So is the replacement of an installed tool that has no
`update`, as before 2.2.0, or whose files match no release. Until step 5, nothing is installed
or replaced:

1. Download the three files into a new, empty folder. On Linux, make the two shell files
   executable there:

   ```sh
   NEW=$(mktemp -d) &&
     gh release download vX.Y.Z -R OWNER/repo-standard --pattern 'release-seal*' --dir "$NEW" &&
     chmod +x "$NEW/release-seal" "$NEW/release-seal-askpass"
   ```

2. Verify each of the three files, with `FILE` for its name. Any failure stops the install:

   ```sh
   gh release verify-asset vX.Y.Z "$NEW/FILE" -R OWNER/repo-standard &&
     gh attestation verify "$NEW/FILE" -R OWNER/repo-standard --deny-self-hosted-runners \
       --signer-workflow OWNER/repo-standard/.github/workflows/release.yml \
       --source-ref refs/heads/main
   ```

   The first proves the file is an asset of that release. The second proves that the release
   workflow built it on `main`, so a release made by hand fails.
3. In a clone of repo-standard, up to date on `main`, audit repo-standard itself. Every line
   must say `ok`; `history` names any commit that reached `main` without a pull request. A warn
   that a run has not ended yet means: wait, and run it again:

   ```sh
   tools/status --checks history,health repo-standard
   ```

4. When `FOLDER` holds an older tool, read the change of each file. This is the only check
   against a change merged with the maintainer's own account (SECURITY.md, Known exposure). A
   first installation has no older file to compare, so it trusts the release:

   ```sh
   for f in release-seal release-seal-askpass release-seal.ps1; do
     echo "== $f"
     [ -f "$NEW/$f" ] || { echo "$NEW/$f is missing: install nothing"; break; }
     if [ -f "FOLDER/$f" ]; then
       git -c core.autocrlf=false diff --no-index --text --no-ext-diff --no-textconv \
         --no-color "FOLDER/$f" "$NEW/$f" ||
         [ $? -eq 1 ] || { echo "cannot compare $f: install nothing"; break; }
     else
       echo "FOLDER has no $f, so all of it is new:"
       cat "$NEW/$f"
     fi
   done | LC_ALL=C sed 's/\r$//' | LC_ALL=C tr '\000-\010\013-\037\177-\377' '?'
   ```

   A `?` stands for a control character or a byte outside ASCII, which could hide a line on the
   terminal; the three files hold none. A file that did not change prints only its `==` line.
   `git diff` exits 1 when the files differ, so only a missing file or another error stops the
   block.

5. Only then move the three files into `FOLDER`, over any older ones. On Windows, close the seal
   dialog first. The block also removes the file `updating` that an unfinished update leaves,
   since `seal` refuses while it exists:

   ```sh
   mkdir -p FOLDER &&
     mv "$NEW/release-seal" "$NEW/release-seal-askpass" "$NEW/release-seal.ps1" FOLDER/ &&
     rm -f FOLDER/updating &&
     rmdir "$NEW"
   ```

It also needs:

- `FOLDER/config` with two lines: `SIGNING_KEY=` the offline key's private file, and
  `ALLOWED_SIGNERS=` the allowed signers file that the hosts trust, principal `maintainer`.
- On Windows, a shortcut "Seal NAME release" per repository with `SEAL=yes`, beside the three
  files, with this target:

  ```
  powershell.exe -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File "FOLDER\release-seal.ps1" -Repo OWNER/NAME
  ```

### Update

The installed tool updates itself, in two calls from a terminal, in Git Bash on Windows. The
first checks the release and installs nothing:

```sh
FOLDER/release-seal update --repo OWNER/repo-standard --version X.Y.Z
```

It stops at the first check that fails:

- the three files in `FOLDER` are those of a release; if not, install by hand as above;
- the release is published, immutable, drafted by GitHub Actions (`github-actions[bot]`) and newer, and its
  commit is on `main`;
- each commit on `main` since the installed release came from a merged pull request;
- each new file is an asset of the release, the release workflow built it on `main` from that
  commit, and it equals its file in `tools/` at the tag.

Then it prints the pull requests that changed the tool, the change of its three files, and a
code. A `?` there stands for a control character or a byte outside ASCII, which could hide a
line on the terminal; the three files hold none.

Read the change: it is the only check against a change merged with the maintainer's own
account (SECURITY.md, Known exposure). The second call checks everything again and installs only
when the change still has that code. On Windows, close the seal dialog first:

```sh
FOLDER/release-seal update --repo OWNER/repo-standard --version X.Y.Z --accept CODE
```

A replace that stops halfway leaves the file `FOLDER/updating`, and `seal` refuses until an
update finishes. Run the two calls again; they install all three files.

The tool keeps its mirrors in `FOLDER/mirrors/`. SECURITY.md, Known exposure, says what it does
and never does.

A seal run that is interrupted during the push may still have reached GitHub. The mirror holds
a seal only once GitHub has it, so run `versions` again: `sealed` means the seal is on GitHub,
verified before the push, and stays. `unsealed` means nothing was pushed; seal again.

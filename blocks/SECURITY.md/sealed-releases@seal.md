## Sealed releases

The maintainer seals each release of this repository, and the maintainer's own hosts install a
release only when it is sealed. Anyone else downloads and installs a release without a seal: the
seal guards the maintainer's hosts and is no condition for using the software.

A seal is an annotated tag `seal/vX.Y.Z` on the commit of the published release `vX.Y.Z`. Its
message is `<repository> vX.Y.Z`, and it is signed with the maintainer's offline SSH key.

The maintainer seals after the publish, with a seal tool that first checks the release:

- it is published and immutable, neither a draft nor a pre-release;
- GitHub Actions drafted it;
- its commit is on `main`, and its `verify` run is green;
- `SEAL=yes` is set once in `.github/standard.conf` at that commit. The tool refuses a release
  made before the repository set `SEAL=yes`.

Each of the maintainer's hosts checks the seal with `git verify-tag` against its own root-owned
list of allowed signers. It also checks:

- the seal's message;
- that the seal and `vX.Y.Z` name the same commit, and that this commit is on `main`;
- that no tag it has seen has moved;
- that the version is newer.

It needs no GitHub token for any of these checks and calls no API.

A host that runs a release pinned in its own files may instead have the seal verified on the
reviewed change that moves the pin, before the pin moves. The Release contract in
`CONTRIBUTING.md` then says how.

How the seal protects the hosts:

- A stolen GitHub token or session can publish a release but cannot seal it, so none of the
  maintainer's hosts installs that release.
- A seal never moves and is never deleted. A tag ruleset on GitHub refuses to delete or move any
  `seal/*` tag, for every login, and the maintainer's regular audit checks that it is in place.
- A release that the maintainer's hosts must not install stays unsealed, or is held on them as
  the Release contract in `CONTRIBUTING.md` says.

## The repository standard

Files listed in `.github/standard/MANIFEST` are copies of the repository standard, and so is each
block between `standard:begin` and `standard:end` markers. Never edit them here: change
repo-standard, release it, and sync with a `chore/standard-X.Y.Z` pull request. CI fails when a
copy or block differs, or changes on a branch other than `chore/standard-*`. A pull request that
switches `VISIBILITY` or `SEAL`, or moves off `RELEASE_KIND=legacy`, changes blocks or copies, so
it comes from a `chore/standard-*` branch too. An exemption, an accepted finding, a dropped check,
a switch to `RELEASE_KIND=legacy` or anything else that rule 10 in `.github/standard/README.md`
counts as loosening comes in a `chore/privacy-*` pull request of its own.

When a private repository goes public, it does so in this order. A pull request sets
`VISIBILITY=public`, and `tools/sync` writes the public block texts into it. The maintainer
switches the repository to public on GitHub and turns on the security settings and the ruleset
those texts promise. A new commit on that branch reruns its checks; a rerun from the Actions page
keeps the old private flag. Then that pull request merges before anything else: until it does,
`main` says private while GitHub says public, and CI on `main` and `tools/status` fail.

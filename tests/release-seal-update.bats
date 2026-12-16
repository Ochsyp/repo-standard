#!/usr/bin/env bats
# release-seal-update.bats of repo-standard: release-seal update, which replaces the seal tool's
# three files from a checked release. It runs against the gh stub with fixed replies and a bare
# local repo-standard whose tags hold the tool. The installed tool is the copy that runs, so the
# tool under test also replaces itself. Every value is synthetic; no key or seal is needed.

# The sh -c scripts are single-quoted, and bats runs each test in a subshell, both on purpose.
# shellcheck disable=SC2016,SC2030,SC2031,SC2034
load helpers

OWNER=example-owner
NAME='repo-standard'
SLUG=$OWNER/$NAME
FILES='release-seal release-seal-askpass release-seal.ps1'

# The origin, once per file. Main has v1.0.0 with the tool of this checkout, a change of the tool,
# and v1.1.0; v1.2.0 sits on a branch beside main; then main has one more commit and v1.3.0.
setup_file() {
    local work=$BATS_FILE_TMPDIR/work origin=$BATS_FILE_TMPDIR/remote/$OWNER/$NAME.git
    export GIT_CONFIG_GLOBAL=$BATS_FILE_TMPDIR/gitconfig GIT_CONFIG_NOSYSTEM=1
    printf '[user]\n\tname = Seal Test\n\temail = seal-test@example.invalid\n' > "$GIT_CONFIG_GLOBAL"
    mkdir -p "${origin%/*}" "$work"
    git init -q --bare "$origin"
    git init -q -b main "$work"
    mkdir -p "$work/tools"
    cp "$REPO_ROOT/tools/release-seal" "$REPO_ROOT/tools/release-seal-askpass" "$work/tools/"
    # git stores the .ps1 with LF; the release asset has CRLF.
    tr -d '\r' < "$REPO_ROOT/tools/release-seal.ps1" > "$work/tools/release-seal.ps1"
    printf '1.0.0\n' > "$work/VERSION"
    git -C "$work" add -A
    git -C "$work" commit -q -m "chore(release): 1.0.0 (#1)"
    git -C "$work" tag v1.0.0
    printf '# A change for 1.1.0.\n' >> "$work/tools/release-seal"
    git -C "$work" commit -q -a -m "feat: the seal tool changes (#2)"
    printf '1.1.0\n' > "$work/VERSION"
    git -C "$work" commit -q -a -m "chore(release): 1.1.0 (#3)"
    git -C "$work" tag v1.1.0
    git -C "$work" switch -q -c side
    printf '1.2.0\n' > "$work/VERSION"
    printf '# A change beside main.\n' >> "$work/tools/release-seal"
    git -C "$work" commit -q -a -m "chore: a release beside main"
    git -C "$work" tag v1.2.0
    git -C "$work" switch -q main
    printf 'Text.\n' > "$work/README.md"
    git -C "$work" add README.md
    git -C "$work" commit -q -m "docs: a text"
    printf '1.3.0\n' > "$work/VERSION"
    git -C "$work" commit -q -a -m "chore(release): 1.3.0 (#5)"
    git -C "$work" tag v1.3.0
    git -C "$work" push -q "$origin" main side v1.0.0 v1.1.0 v1.2.0 v1.3.0
}

setup() {
    local v
    isolate_home
    printf '[user]\n\tname = Seal Test\n\temail = seal-test@example.invalid\n' > "$GIT_CONFIG_GLOBAL"
    # shellcheck source=tools/release-seal
    SEAL_LIB=1 source "$REPO_ROOT/tools/release-seal"
    stub_init
    export STUB_GH=$BATS_TEST_TMPDIR/gh STUB_GH_READONLY=1
    mkdir -p "$STUB_GH"
    cp -R "$BATS_FILE_TMPDIR/remote" "$BATS_TEST_TMPDIR/remote"
    ORIGIN=$BATS_TEST_TMPDIR/remote/$SLUG.git
    mkdir -p "$BATS_TEST_TMPDIR/seal-home"
    SEAL_HOME=$(CDPATH='' cd -- "$BATS_TEST_TMPDIR/seal-home" && pwd)
    # update needs no key, but seal does; empty files let seal reach its own refusal.
    : > "$SEAL_HOME/key"
    : > "$SEAL_HOME/signers"
    printf 'SIGNING_KEY=key\nALLOWED_SIGNERS=signers\nGIT_BASE=%s\n' "$BATS_TEST_TMPDIR/remote" \
        > "$SEAL_HOME/config"
    install_release 1.0.0
    for v in 1.0.0 1.1.0 1.2.0 1.3.0; do
        release_ok "$v"
        assets_of "$v"
    done
    prs_merged
}

# Make the gh call ARGS print stdin, write ERR on stderr when set, and exit with RC when set.
gh_reply() {
    local key
    key=$(gh_key "$@")
    cat > "$STUB_GH/$key"
    if [[ -n ${RC:-} ]]; then printf '%s\n' "$RC" > "$STUB_GH/$key.rc"; else rm -f "$STUB_GH/$key.rc"; fi
    if [[ -n ${ERR:-} ]]; then printf '%s\n' "$ERR" > "$STUB_GH/$key.err"; else rm -f "$STUB_GH/$key.err"; fi
}

# The name of the gh stub's reply file for the call ARGS, as stub-bin/gh builds it.
gh_key() {
    local key
    key=$(printf '%s ' "$@" | sed 's/[^A-Za-z0-9.-]\{1,\}/_/g')
    if (( ${#key} > 120 )); then key=$(printf '%s' "$key" | sha256sum | cut -c 1-64); fi
    printf '%s\n' "$key"
}

# The commit of the tag $1 in the origin.
commit_of() {
    git -C "$ORIGIN" rev-parse "$1^{commit}"
}

# Print the file tools/$2 at the tag v$1 as its release asset: the .ps1 with CRLF.
asset_bytes() {
    if [[ $2 == *.ps1 ]]; then
        git -C "$ORIGIN" cat-file blob "v$1:tools/$2" | sed 's/$/\r/'
    else
        git -C "$ORIGIN" cat-file blob "v$1:tools/$2"
    fi
}

# The stub's assets of v$1: the three files, as the release workflow uploads them.
assets_of() {
    local f
    mkdir -p "$STUB_GH/assets-v$1"
    for f in $FILES; do asset_bytes "$1" "$f" > "$STUB_GH/assets-v$1/$f"; done
}

# Install the files of v$1 into the seal home by hand, with the modes the hand steps give them.
install_release() {
    local f
    for f in $FILES; do asset_bytes "$1" "$f" > "$SEAL_HOME/$f"; done
    chmod 755 "$SEAL_HOME/release-seal" "$SEAL_HOME/release-seal-askpass"
    chmod 644 "$SEAL_HOME/release-seal.ps1"
}

# The stub's view of the release v$1: published, immutable, drafted by the bot.
release_ok() {
    printf 'false\tfalse\ttrue\tgithub-actions[bot]\t2026-11-14T10:00:00Z\n' |
        gh_reply api "repos/$SLUG/releases/tags/v$1" --jq "$JQ_RELEASE"
}

# Every commit of the origin came from a merged pull request, named after its subject.
prs_merged() {
    local sha subject
    while read -r sha subject; do
        printf '#9 %s\n' "$subject" | gh_reply api "repos/$SLUG/commits/$sha/pulls" --jq "$JQ_PULLS"
    done < <(git -C "$ORIGIN" log --all --format='%H %s')
}

# The gh calls that check the downloaded file $1 of v$2.
verify_asset_call() {
    printf '%s\n' release verify-asset "v$2" "$SEAL_HOME/.update/$1" -R "$SLUG"
}
attestation_call() {
    printf '%s\n' attestation verify "$SEAL_HOME/.update/$1" --repo "$SLUG" \
        --signer-workflow "$SLUG/.github/workflows/release.yml" --source-ref refs/heads/main \
        --source-digest "$(commit_of "v$2")" --deny-self-hosted-runners
}

# Run the installed tool's update with ARGS, the stubs first on PATH, through bats `run`.
run_update() {
    run --separate-stderr env PATH="${STUB_BIN}:$REPO_ROOT/.github/standard/tests/stub-bin:$PATH" \
        bash "$SEAL_HOME/release-seal" update --repo "$SLUG" "$@" --home "$SEAL_HOME"
}

# What the seal home holds outside the folders the tool makes for its mirrors: each path, and each file's contents and mode.
home_state() {
    (
        cd "$SEAL_HOME" || exit 1
        find . \( -path ./mirrors -o -path ./no-hooks \) -prune -o -print | LC_ALL=C sort
        find . \( -path ./mirrors -o -path ./no-hooks \) -prune -o -type f -print | LC_ALL=C sort | while IFS= read -r f; do
            printf '%s %s %s\n' "$(sha256sum < "$f" | cut -c 1-64)" "$(stat -c %A "$f")" "$f"
        done
    )
}

# The code that the first call printed.
code_of() {
    awk -F '\t' '$1 == "code" { print $2 }' <<< "$output"
}

# Fail unless a line of the output starts with $1.
has() {
    P=$1 awk 'index($0, ENVIRON["P"]) == 1 { found = 1 } END { exit !found }' <<< "$output" ||
        { printf 'no line starting with "%s" in:\n%s\n%s\n' "$1" "$output" "$stderr" >&2; return 1; }
}

# Fail unless the update refused with exit $1 and the seal home is as $2 holds it.
refused_unchanged() {
    [ "$status" -eq "$1" ] || { printf 'exit %s\n%s\n%s\n' "$status" "$output" "$stderr" >&2; return 1; }
    [ "$(home_state)" = "$2" ] || { diff <(printf '%s\n' "$2") <(home_state) >&2; return 1; }
}

@test "update's first call checks the release, shows the change with a code, and changes nothing" {
    local before f
    before=$(home_state)
    run_update --version 1.1.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    has $'check\tok\tinstalled\tv1.0.0'
    for f in published drafted newer commit merged asset attested source; do has $'check\tok\t'"$f"$'\t'; done
    has $'pr\t#9 feat: the seal tool changes (#2)'
    [ "$(grep -c $'^pr\t' <<< "$output")" -eq 1 ]
    [[ $output == *$'\n+# A change for 1.1.0.\n'* ]]
    [[ $(code_of) =~ ^[0-9a-f]{12}$ ]]
    [[ $stderr == *"--accept $(code_of)"* ]]
    [ "$(home_state)" = "$before" ]
    # Each file was checked as the release's asset and by its attestation.
    for f in $FILES; do
        grep -qxF "gh $(verify_asset_call "$f" 1.1.0 | paste -s -d ' ' -)" "$STUB_LOG"
        grep -qxF "gh $(attestation_call "$f" 1.1.0 | paste -s -d ' ' -)" "$STUB_LOG"
    done
    run grep -E '^gh (release (create|upload|edit|delete)|api .*(-X|--method|-f|--field))' "$STUB_LOG"
    [ "$status" -eq 1 ]
}

@test "update with the code installs the three files of the release, and the tool replaces itself" {
    local f entries
    run_update --version 1.1.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    entries=$(cd "$SEAL_HOME" && find . -mindepth 1 -maxdepth 1 | LC_ALL=C sort)
    run_update --version 1.1.0 --accept "$(code_of)"
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    has $'installed\tv1.1.0'
    for f in $FILES; do
        cmp "$SEAL_HOME/$f" <(asset_bytes 1.1.0 "$f")
    done
    [ "$(cd "$SEAL_HOME" && find . -mindepth 1 -maxdepth 1 | LC_ALL=C sort)" = "$entries" ]
    case $OSTYPE in
        msys* | cygwin*) ;;
        *)
            [ "$(stat -c %A "$SEAL_HOME/release-seal")" = -rwxr-xr-x ]
            [ "$(stat -c %A "$SEAL_HOME/release-seal-askpass")" = -rwxr-xr-x ]
            [ "$(stat -c %A "$SEAL_HOME/release-seal.ps1")" = -rw-r--r-- ]
            ;;
    esac
    # The new tool runs, and knows that it is installed. v1.3.0 has the same three files, and the
    # newest release with them counts.
    run_update --version 1.3.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    has $'check\tok\tinstalled\tv1.3.0'
    [[ $stderr == *"v1.3.0 is installed already"* ]]
    [ -z "$(code_of)" ]
}

@test "a wrong code, or the code of another change, installs nothing" {
    local before code
    before=$(home_state)
    run_update --version 1.3.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    code=$(code_of)
    run_update --version 1.1.0 --accept 0123456789ab
    refused_unchanged 1 "$before"
    [[ $stderr == *"the code 0123456789ab does not match the change"* ]]
    run_update --version 1.1.0 --accept "$code"
    refused_unchanged 1 "$before"
}

@test "files installed by hand are known by their contents, whatever their modes and the .ps1's line ends" {
    chmod 700 "$SEAL_HOME/release-seal" "$SEAL_HOME/release-seal-askpass"
    chmod 600 "$SEAL_HOME/release-seal.ps1"
    run_update --version 1.1.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    has $'check\tok\tinstalled\tv1.0.0'
    git -C "$ORIGIN" cat-file blob v1.0.0:tools/release-seal.ps1 > "$SEAL_HOME/release-seal.ps1"
    run_update --version 1.1.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    has $'check\tok\tinstalled\tv1.0.0'
}

@test "installed files that match no release stop the update, also when one is missing" {
    local before
    printf '# changed here\n' >> "$SEAL_HOME/release-seal-askpass"
    before=$(home_state)
    run_update --version 1.1.0
    refused_unchanged 1 "$before"
    has $'check\tFAIL\tinstalled\t'
    [[ $output == *"install it by hand"* ]]
    install_release 1.0.0
    rm "$SEAL_HOME/release-seal.ps1"
    before=$(home_state)
    run_update --version 1.1.0
    refused_unchanged 1 "$before"
    has $'check\tFAIL\tinstalled\t'
}

@test "update refuses a release that is a draft, a pre-release, not immutable or drafted by hand" {
    local before reply reason
    before=$(home_state)
    for reply in $'true\tfalse\ttrue\tgithub-actions[bot]\t|published\tv1.1.0 is a draft' \
        $'false\ttrue\ttrue\tgithub-actions[bot]\t2026-11-14T10:00:00Z|published\tv1.1.0 is a pre-release' \
        $'false\tfalse\tfalse\tgithub-actions[bot]\t2026-11-14T10:00:00Z|published\tv1.1.0 is not immutable' \
        $'false\tfalse\ttrue\texample-user\t2026-11-14T10:00:00Z|drafted\tv1.1.0 was drafted by example-user'; do
        reason=${reply#*|}
        printf '%s\n' "${reply%%|*}" | gh_reply api "repos/$SLUG/releases/tags/v1.1.0" --jq "$JQ_RELEASE"
        run_update --version 1.1.0
        refused_unchanged 1 "$before"
        has $'check\tFAIL\t'"$reason"
    done
}

@test "update tells a missing release from one GitHub cannot read" {
    local before
    before=$(home_state)
    RC=1 ERR='gh: Not Found (HTTP 404)' gh_reply api "repos/$SLUG/releases/tags/v1.1.0" --jq "$JQ_RELEASE" < /dev/null
    run_update --version 1.1.0
    refused_unchanged 1 "$before"
    has $'check\tFAIL\tpublished\tno release v1.1.0'
    RC=1 ERR='gh: Bad Gateway (HTTP 502)' gh_reply api "repos/$SLUG/releases/tags/v1.1.0" --jq "$JQ_RELEASE" < /dev/null
    run_update --version 1.1.0
    refused_unchanged 2 "$before"
    [[ $stderr == *"cannot read the release v1.1.0"* ]]
    run grep -c $'^check\tok\tpublished' <<< "$output"
    [ "$output" = 0 ]
}

@test "update refuses an older version and says when the version is installed already" {
    local before
    # The files of v1.1.0 are also those of v1.3.0, the newest release with them.
    install_release 1.1.0
    before=$(home_state)
    run_update --version 1.0.0
    refused_unchanged 1 "$before"
    has $'check\tFAIL\tnewer\tv1.0.0 is not newer than the installed v1.3.0'
    run_update --version 1.3.0
    refused_unchanged 0 "$before"
    [[ $stderr == *"v1.3.0 is installed already"* ]]
}

@test "update refuses a release whose commit is not on main, and stops at a tag that moved" {
    local before
    before=$(home_state)
    run_update --version 1.2.0
    refused_unchanged 1 "$before"
    has $'check\tFAIL\tcommit\tthe commit of v1.2.0 is not on main'
    git -C "$ORIGIN" tag -f v1.1.0 v1.0.0 > /dev/null
    run_update --version 1.1.0
    refused_unchanged 2 "$before"
    [[ $stderr == *"a tag moved since the last fetch"* ]]
}

@test "update refuses when a commit on main came without a merged pull request, and stops when it cannot tell" {
    local before sha
    before=$(home_state)
    sha=$(git -C "$ORIGIN" rev-parse 'v1.3.0^')
    : | gh_reply api "repos/$SLUG/commits/$sha/pulls" --jq "$JQ_PULLS"
    run_update --version 1.3.0
    refused_unchanged 1 "$before"
    has $'check\tFAIL\tmerged\t'"${sha:0:12} reached main without a merged pull request"
    RC=1 ERR='gh: Bad Gateway (HTTP 502)' gh_reply api "repos/$SLUG/commits/$sha/pulls" --jq "$JQ_PULLS" < /dev/null
    run_update --version 1.3.0
    refused_unchanged 2 "$before"
    [[ $stderr == *"cannot read the pull requests of ${sha:0:12}"* ]]
    run grep -c $'^check\tok\tmerged' <<< "$output"
    [ "$output" = 0 ]
}

@test "update refuses a file that is no asset of the release, has no attestation, or differs from the tag" {
    local before
    before=$(home_state)
    mapfile -t call < <(verify_asset_call release-seal.ps1 1.1.0)
    RC=1 gh_reply "${call[@]}" < /dev/null
    run_update --version 1.1.0
    refused_unchanged 1 "$before"
    has $'check\tFAIL\tasset\tgh release verify-asset does not confirm release-seal.ps1 of v1.1.0'
    rm "$STUB_GH/$(gh_key "${call[@]}").rc"
    mapfile -t call < <(attestation_call release-seal-askpass 1.1.0)
    RC=1 gh_reply "${call[@]}" < /dev/null
    run_update --version 1.1.0
    refused_unchanged 1 "$before"
    has $'check\tFAIL\tattested\t'
    rm "$STUB_GH/$(gh_key "${call[@]}").rc"
    printf '# not from the tag\n' >> "$STUB_GH/assets-v1.1.0/release-seal"
    run_update --version 1.1.0
    refused_unchanged 1 "$before"
    has $'check\tFAIL\tsource\trelease-seal differs from tools/release-seal at v1.1.0'
}

@test "update stops when a file cannot be downloaded" {
    local before
    before=$(home_state)
    rm "$STUB_GH/assets-v1.1.0/release-seal-askpass"
    run_update --version 1.1.0
    refused_unchanged 2 "$before"
    [[ $stderr == *"cannot download release-seal-askpass of v1.1.0"* ]]
}

@test "a replace that breaks off stops seal until a later update installs all three files" {
    local code real
    run_update --version 1.1.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    code=$(code_of)
    # mv fails on its second call, as a rename over a file Windows holds open does.
    real=$(command -v mv)
    mkstub mv << EOF
n=\$(( \$(cat "\$BATS_TEST_TMPDIR/mv-count" 2> /dev/null || echo 0) + 1 ))
echo "\$n" > "\$BATS_TEST_TMPDIR/mv-count"
[ "\$n" -ne 2 ] || exit 1
exec '$real' "\$@"
EOF
    run_update --version 1.1.0 --accept "$code"
    [ "$status" -eq 1 ]
    [[ $stderr == *"run update again"* ]]
    [ "$(cat "$SEAL_HOME/updating")" = $'v1.1.0\nv1.0.0' ]
    # seal refuses; check only reads and still runs.
    run --separate-stderr bash "$REPO_ROOT/tools/release-seal" seal --repo "$SLUG" --version 1.1.0 --home "$SEAL_HOME"
    [ "$status" -eq 2 ]
    [[ $stderr == *"an update to v1.1.0 did not finish"* ]]
    run --separate-stderr env PATH="$REPO_ROOT/.github/standard/tests/stub-bin:$PATH" \
        bash "$REPO_ROOT/tools/release-seal" check --repo "$SLUG" --version 1.1.0 --home "$SEAL_HOME"
    [[ $stderr != *"did not finish"* ]]
    [ "$status" -ne 2 ]
    # The files are a mix, so the version the update replaced is not installed, and no older one.
    rm "$STUB_BIN/mv"
    run_update --version 1.0.0
    [ "$status" -eq 1 ]
    has $'check\tFAIL\tnewer\tv1.0.0 is not newer than the installed v1.0.0'
    [ -e "$SEAL_HOME/updating" ]
    # The rerun takes the installed version from the marker.
    run_update --version 1.1.0 --accept "$code"
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    [[ $stderr == *"an update to v1.1.0 did not finish"* ]]
    has $'check\tok\tinstalled\tv1.0.0'
    has $'installed\tv1.1.0'
    [ ! -e "$SEAL_HOME/updating" ]
    for f in $FILES; do cmp "$SEAL_HOME/$f" <(asset_bytes 1.1.0 "$f"); done
}

# Release v1.4.0 on main, whose tools/release-seal has the bytes printf makes of $1 after its
# first line, where git looks for a NUL.
release_with_tool_bytes() {
    local work=$BATS_TEST_TMPDIR/work tool
    git clone -q -b main "$ORIGIN" "$work"
    tool=$work/tools/release-seal
    # shellcheck disable=SC2059 # $1 holds printf escapes on purpose.
    { head -n 1 "$tool"; printf "$1"; tail -n +2 "$tool"; } > "$tool.new"
    mv "$tool.new" "$tool"
    printf '1.4.0\n' > "$work/VERSION"
    git -C "$work" commit -q -a -m "chore(release): 1.4.0 (#6)"
    git -C "$work" tag v1.4.0
    git -C "$work" push -q origin main v1.4.0
    release_ok 1.4.0
    assets_of 1.4.0
    prs_merged
}

@test "the change is shown with its control characters and other bytes made visible, so none can hide a line" {
    # A line that would erase the line above it on a terminal, the one-byte CSI of C1 in UTF-8,
    # and a right-to-left override that reorders a line.
    release_with_tool_bytes 'evil=1\n# \033[1A\033[2Kharmless\n# \302\2332K\n# \342\200\256tfel\n'
    run_update --version 1.4.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    [[ $output != *$'\033'* && $output != *$'\302'* && $output != *$'\342'* ]]
    [[ $output == *$'\n+evil=1\n+# ?[1A?[2Kharmless\n+# ??2K\n+# ???tfel\n'* ]] ||
        { printf '%s\n' "$output" >&2; return 1; }
}

@test "a NUL byte in a file still shows the changed lines, not only that a binary file differs" {
    release_with_tool_bytes 'evil=1\n# \000\n'
    run_update --version 1.4.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    [[ $output != *'Binary files'* ]]
    [[ $output == *$'\n+evil=1\n+# ?\n'* ]]
}

@test "update refuses when no commit lies between the installed release and the new one" {
    # v1.4.0 on the commit of v1.3.0, while an update from v1.3.0 has not finished.
    git -C "$ORIGIN" tag v1.4.0 v1.3.0
    release_ok 1.4.0
    assets_of 1.4.0
    install_release 1.3.0
    printf 'v1.4.0\nv1.3.0\n' > "$SEAL_HOME/updating"
    run_update --version 1.4.0
    [ "$status" -eq 1 ]
    has $'check\tFAIL\tmerged\tno commit on main lies between v1.3.0 and v1.4.0'
}

@test "a file in its home that cannot be read stops update with its name" {
    local real
    real=$(command -v git)
    mkstub git << EOF
[[ \${1:-} != hash-object ]] || exit 1
exec '$real' "\$@"
EOF
    run_update --version 1.1.0
    [ "$status" -eq 2 ]
    [[ $stderr == *"cannot read release-seal in its home"* ]]
    [[ $output != *"match no release"* ]]
}

@test "a staging folder left by an interrupted run is cleared by the next run" {
    local before
    before=$(home_state)
    mkdir -p "$SEAL_HOME/.update"
    printf 'left over\n' > "$SEAL_HOME/.update/release-seal"
    run_update --version 1.1.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    has $'check\tok\tsource\t'
    [ "$(home_state)" = "$before" ]
}

@test "ghr lets gh download and verify release assets, and still refuses every change" {
    PATH=$REPO_ROOT/.github/standard/tests/stub-bin:$PATH
    run ghr release download v1.1.0 -R "$SLUG" --pattern release-seal --dir "$BATS_TEST_TMPDIR/d"
    [ "$status" -eq 0 ]
    run ghr release verify-asset v1.1.0 "$BATS_TEST_TMPDIR/d/release-seal" -R "$SLUG"
    [ "$status" -eq 0 ]
    run ghr attestation verify "$BATS_TEST_TMPDIR/d/release-seal" --repo "$SLUG"
    [ "$status" -eq 0 ]
    for args in 'release create v1.1.0' 'release upload v1.1.0 x' 'release delete v1.1.0' \
        'release edit v1.1.0' 'attestation download x' 'repo delete x'; do
        # shellcheck disable=SC2086 # the words split on purpose.
        run ghr $args
        [ "$status" -eq 97 ] || { printf '%s: %s\n' "$args" "$status" >&2; return 1; }
    done
}

@test "usage: update needs a version, and --accept takes a code of 12 hex digits, for update only" {
    run --separate-stderr bash "$REPO_ROOT/tools/release-seal" update --repo "$SLUG" --home "$SEAL_HOME"
    [ "$status" -eq 64 ]
    run --separate-stderr bash "$REPO_ROOT/tools/release-seal" update --repo "$SLUG" --version 1.1.0 \
        --accept 0123 --home "$SEAL_HOME"
    [ "$status" -eq 64 ]
    run --separate-stderr bash "$REPO_ROOT/tools/release-seal" check --repo "$SLUG" --version 1.1.0 \
        --accept 0123456789ab --home "$SEAL_HOME"
    [ "$status" -eq 64 ]
    run_update --version 1.1.0 --accept 0123456789ab
    [ "$status" -eq 1 ]
}

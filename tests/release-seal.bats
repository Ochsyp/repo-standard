#!/usr/bin/env bats
# release-seal.bats of repo-standard: tools/release-seal, the seal tool, against the gh stub
# with fixed replies, a bare local origin, and throwaway SSH keys with a passphrase that an
# askpass stub types. The tests source the tool with SEAL_LIB=1 for its jq filters, so each stub
# reply answers exactly the call the tool makes. Every value is synthetic.

# The sh -c scripts are single-quoted, and bats runs each test in a subshell, both on purpose.
# shellcheck disable=SC2016,SC2030,SC2031,SC2034
load helpers

OWNER=example-owner
NAME=example
SLUG=$OWNER/$NAME
PASS='correct horse seal'

# Build the origin and two keys once per file. Main has v1.0.0, a feature, and v1.1.0 and v1.1.1
# on one commit whose VERSION reads 1.1.0; v1.2.0 sits on a branch beside main. Their configs say
# SEAL=yes. Then main has v1.3.0 to v1.7.0, each with a config that fails the check its own way,
# and a last commit that says SEAL=yes again.
setup_file() {
    local work=$BATS_FILE_TMPDIR/work origin=$BATS_FILE_TMPDIR/remote/$OWNER/$NAME.git spec v
    export GIT_CONFIG_GLOBAL=$BATS_FILE_TMPDIR/gitconfig GIT_CONFIG_NOSYSTEM=1
    printf '[user]\n\tname = Seal Test\n\temail = seal-test@example.invalid\n' > "$GIT_CONFIG_GLOBAL"
    mkdir -p "${origin%/*}"
    git init -q --bare "$origin"
    git init -q -b main "$work"
    printf '1.0.0\n' > "$work/VERSION"
    mkdir -p "$work/.github"
    printf 'NAME=example\nSEAL=yes\n' > "$work/.github/standard.conf"
    git -C "$work" add VERSION .github/standard.conf
    git -C "$work" commit -q -m "chore(release): 1.0.0 (#1)"
    git -C "$work" tag v1.0.0
    printf 'Text.\n' > "$work/README.md"
    git -C "$work" add README.md
    git -C "$work" commit -q -m "feat: a feature (#2)"
    printf '1.1.0\n' > "$work/VERSION"
    git -C "$work" commit -q -a -m "chore(release): 1.1.0 (#3)"
    git -C "$work" tag v1.1.0
    git -C "$work" tag v1.1.1
    git -C "$work" switch -q -c side
    printf '1.2.0\n' > "$work/VERSION"
    git -C "$work" commit -q -a -m "chore: a release beside main"
    git -C "$work" tag v1.2.0
    git -C "$work" switch -q main
    # SEAL=no, no SEAL line, SEAL twice, no config, and a value that is not yes.
    for spec in '1.3.0|NAME=example\nSEAL=no' '1.4.0|NAME=example' \
        '1.5.0|NAME=example\nSEAL=yes\nSEAL=yes' '1.6.0|-' '1.7.0|NAME=example\nSEAL=Yes'; do
        v=${spec%%|*}
        printf '%s\n' "$v" > "$work/VERSION"
        if [[ ${spec#*|} == - ]]; then
            git -C "$work" rm -q .github/standard.conf
        else
            mkdir -p "$work/.github"
            # shellcheck disable=SC2059 # the spec holds the \n escapes on purpose.
            printf "${spec#*|}\n" > "$work/.github/standard.conf"
        fi
        git -C "$work" add -A
        git -C "$work" commit -q -m "chore(release): $v"
        git -C "$work" tag "v$v"
    done
    mkdir -p "$work/.github"
    printf 'NAME=example\nSEAL=yes\n' > "$work/.github/standard.conf"
    git -C "$work" add -A
    git -C "$work" commit -q -m "chore: SEAL=yes again"
    git -C "$work" push -q "$origin" main side v1.0.0 v1.1.0 v1.1.1 v1.2.0 v1.3.0 v1.4.0 v1.5.0 \
        v1.6.0 v1.7.0
    ssh-keygen -q -t ed25519 -N "$PASS" -C seal-test -f "$BATS_FILE_TMPDIR/key"
    ssh-keygen -q -t ed25519 -N "$PASS" -C other-test -f "$BATS_FILE_TMPDIR/other"
    printf 'maintainer namespaces="git" %s\n' "$(cat "$BATS_FILE_TMPDIR/key.pub")" \
        > "$BATS_FILE_TMPDIR/allowed_signers"
}

setup() {
    isolate_home
    printf '[user]\n\tname = Seal Test\n\temail = seal-test@example.invalid\n' > "$GIT_CONFIG_GLOBAL"
    # shellcheck source=tools/release-seal
    SEAL_LIB=1 source "$REPO_ROOT/tools/release-seal"
    export STUB_LOG=$BATS_TEST_TMPDIR/stub.log STUB_GH=$BATS_TEST_TMPDIR/gh STUB_GH_READONLY=1
    mkdir -p "$STUB_GH"
    : > "$STUB_LOG"
    cp -R "$BATS_FILE_TMPDIR/remote" "$BATS_TEST_TMPDIR/remote"
    ORIGIN=$BATS_TEST_TMPDIR/remote/$SLUG.git
    SEAL_HOME=$BATS_TEST_TMPDIR/seal-home
    mkdir -p "$SEAL_HOME"
    write_seal_config "$BATS_FILE_TMPDIR/allowed_signers"
    printf '#!/bin/sh\n[ -z "${SEAL_TEST_CANCEL:-}" ] || exit 1\nprintf "%%s\\n" "$SEAL_TEST_PASS"\n' \
        > "$BATS_TEST_TMPDIR/askpass"
    chmod +x "$BATS_TEST_TMPDIR/askpass"
    # The askpass a desktop session exports for every terminal, as KDE does; the tool must never
    # run it. It logs and refuses.
    printf '#!/bin/sh\nprintf "session-askpass\\n" >> "$STUB_LOG"\nexit 1\n' > "$BATS_TEST_TMPDIR/session-askpass"
    chmod +x "$BATS_TEST_TMPDIR/session-askpass"
    export RELEASE_SEAL_ASKPASS=$BATS_TEST_TMPDIR/askpass SSH_ASKPASS=$BATS_TEST_TMPDIR/session-askpass \
        SEAL_TEST_PASS=$PASS
    unset SEAL_TEST_CANCEL
    release_ok 1.1.0
}

# The seal home's config, with the allowed signers file $1.
write_seal_config() {
    printf 'SIGNING_KEY=%s\nALLOWED_SIGNERS=%s\nGIT_BASE=%s\n' "$BATS_FILE_TMPDIR/key" "$1" \
        "$BATS_TEST_TMPDIR/remote" > "$SEAL_HOME/config"
}

# The name of the gh stub's reply file for the call ARGS, as stub-bin/gh builds it.
gh_key() {
    local key
    key=$(printf '%s ' "$@" | sed 's/[^A-Za-z0-9.-]\{1,\}/_/g')
    if (( ${#key} > 120 )); then key=$(printf '%s' "$key" | sha256sum | cut -c 1-64); fi
    printf '%s\n' "$key"
}

# Make the gh call ARGS print stdin, and exit with RC when that is set.
gh_reply() {
    local key
    key=$(gh_key "$@")
    cat > "$STUB_GH/$key"
    if [[ -n ${RC:-} ]]; then printf '%s\n' "$RC" > "$STUB_GH/$key.rc"; else rm -f "$STUB_GH/$key.rc"; fi
}

# The commit of the tag $1 in the origin.
commit_of() {
    git -C "$ORIGIN" rev-parse "$1^{commit}"
}

# The stub's view of the release vX.Y.Z ($1): published, immutable, drafted by the bot, its
# verify run green, and its pull request.
release_ok() {
    local commit
    commit=$(commit_of "v$1")
    printf 'false\tfalse\ttrue\tgithub-actions[bot]\t2026-11-14T10:00:00Z\n' |
        gh_reply api "repos/$SLUG/releases/tags/v$1" --jq "$JQ_RELEASE"
    printf 'success\n' |
        gh_reply api "repos/$SLUG/actions/workflows/release.yml/runs?event=release&head_sha=$commit&per_page=1" --jq "$JQ_RUN"
    printf '#3 chore(release): %s\n' "$1" | gh_reply api "repos/$SLUG/commits/$commit/pulls" --jq "$JQ_PR"
}

# Run tools/release-seal with ARGS and the test home, the stubs first on PATH, through bats `run`.
run_seal() {
    run --separate-stderr env PATH="$REPO_ROOT/.github/standard/tests/stub-bin:$PATH" \
        bash "$REPO_ROOT/tools/release-seal" "$@" --home "$SEAL_HOME"
}

# Fail unless a line of the output starts with $1.
has() {
    P=$1 awk 'index($0, ENVIRON["P"]) == 1 { found = 1 } END { exit !found }' <<< "$output" ||
        { printf 'no line starting with "%s" in:\n%s\n%s\n' "$1" "$output" "$stderr" >&2; return 1; }
}

# Fail when the origin or the mirror holds the seal of v$1.
refute_sealed() {
    run git -C "$ORIGIN" rev-parse -q --verify "refs/tags/seal/v$1"
    [ "$status" -ne 0 ]
    run git -C "$SEAL_HOME/mirrors/$SLUG.git" rev-parse -q --verify "refs/tags/seal/v$1"
    [ "$status" -ne 0 ]
}

@test "ghr lets gh read only" {
    run ghr api -X POST "repos/$SLUG/git/refs"
    [ "$status" -eq 97 ]
    run ghr api "repos/$SLUG/git/refs" -f ref=refs/tags/x
    [ "$status" -eq 97 ]
    run ghr release create v1.0.0
    [ "$status" -eq 97 ]
}

@test "check passes a published, immutable, bot-drafted release on main and prints its facts" {
    local name
    run_seal check --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    for name in published drafted commit version configured verify unsealed; do
        has $'check\tok\t'"$name"$'\t'
    done
    has $'check\tok\tconfigured\tSEAL=yes at the commit of v1.1.0'
    has $'fact\tcommit\t'"$(commit_of v1.1.0)"
    has $'fact\tpr\t#3 chore(release): 1.1.0'
    has $'fact\tbase\tv1.0.0'
    [ "$(grep -c $'^fact\tsince\t' <<< "$output")" -eq 2 ]
    has $'fact\tsince\t'"$(git -C "$ORIGIN" rev-parse --short 'v1.1.0^{commit}') chore(release): 1.1.0 (#3)"
    run grep -v '^gh api ' "$STUB_LOG"
    [ "$status" -eq 1 ]
}

@test "check fails each check on its own, with its reason" {
    printf 'true\tfalse\ttrue\tgithub-actions[bot]\t\n' |
        gh_reply api "repos/$SLUG/releases/tags/v1.1.0" --jq "$JQ_RELEASE"
    run_seal check --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 1 ]
    has $'check\tFAIL\tpublished\tv1.1.0 is a draft'
    printf 'false\ttrue\ttrue\tgithub-actions[bot]\t2026-11-14T10:00:00Z\n' |
        gh_reply api "repos/$SLUG/releases/tags/v1.1.0" --jq "$JQ_RELEASE"
    run_seal check --repo "$SLUG" --version 1.1.0
    has $'check\tFAIL\tpublished\tv1.1.0 is a pre-release'
    printf 'false\tfalse\tfalse\tgithub-actions[bot]\t2026-11-14T10:00:00Z\n' |
        gh_reply api "repos/$SLUG/releases/tags/v1.1.0" --jq "$JQ_RELEASE"
    run_seal check --repo "$SLUG" --version 1.1.0
    has $'check\tFAIL\tpublished\tv1.1.0 is not immutable'
    printf 'false\tfalse\ttrue\texample-user\t2026-11-14T10:00:00Z\n' |
        gh_reply api "repos/$SLUG/releases/tags/v1.1.0" --jq "$JQ_RELEASE"
    run_seal check --repo "$SLUG" --version 1.1.0
    has $'check\tok\tpublished\t'
    has $'check\tFAIL\tdrafted\tv1.1.0 was drafted by example-user'
    release_ok 1.1.0
    printf 'failure\n' |
        gh_reply api "repos/$SLUG/actions/workflows/release.yml/runs?event=release&head_sha=$(commit_of v1.1.0)&per_page=1" --jq "$JQ_RUN"
    run_seal check --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 1 ]
    has $'check\tFAIL\tverify\tthe verify run of v1.1.0 ended with failure'
    # v1.1.1 sits on the commit whose VERSION reads 1.1.0.
    release_ok 1.1.1
    run_seal check --repo "$SLUG" --version 1.1.1
    [ "$status" -eq 1 ]
    has $'check\tok\tcommit\t'
    has $'check\tFAIL\tversion\tVERSION at the commit of v1.1.1 does not read 1.1.1'
    # v1.2.0 sits on a branch beside main.
    release_ok 1.2.0
    run_seal check --repo "$SLUG" --version 1.2.0
    [ "$status" -eq 1 ]
    has $'check\tFAIL\tcommit\tthe commit of v1.2.0 is not on main'
    # No release and no tag at all.
    RC=1 gh_reply api "repos/$SLUG/releases/tags/v9.9.9" --jq "$JQ_RELEASE" < /dev/null
    run_seal check --repo "$SLUG" --version 9.9.9
    [ "$status" -eq 1 ]
    has $'check\tFAIL\tpublished\tno release v9.9.9'
    has $'check\tFAIL\tcommit\tno tag v9.9.9'
    has $'check\tFAIL\tconfigured\tno tag v9.9.9'
}

@test "check and seal refuse a release whose config at its commit does not say SEAL=yes" {
    local spec v reason
    # Main says SEAL=yes again after these releases; only the config at the release's commit counts.
    for spec in '1.3.0|the config at v1.3.0 does not set SEAL=yes' \
        '1.4.0|the config at v1.4.0 does not set SEAL=yes' \
        '1.5.0|the config at v1.5.0 sets SEAL more than once' \
        '1.6.0|v1.6.0 has no readable .github/standard.conf' \
        '1.7.0|the config at v1.7.0 does not set SEAL=yes'; do
        v=${spec%%|*}
        reason=${spec#*|}
        release_ok "$v"
        run_seal check --repo "$SLUG" --version "$v"
        [ "$status" -eq 1 ] || { printf '%s: exit %s\n%s\n' "$v" "$status" "$output" >&2; return 1; }
        has $'check\tFAIL\tconfigured\t'"$reason"
        has $'check\tok\tcommit\t'
        has $'check\tok\tversion\t'
        has $'check\tok\tunsealed\t'
        run_seal seal --repo "$SLUG" --version "$v"
        [ "$status" -eq 1 ]
        has $'check\tFAIL\tconfigured\t'"$reason"
        refute_sealed "$v"
    done
}

@test "seal pushes seal/vX.Y.Z on the release's commit, which verify-tag accepts for maintainer" {
    local clone=$BATS_TEST_TMPDIR/clone.git
    run_seal seal --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    has $'sealed\tseal/v1.1.0\t'"$(git -C "$ORIGIN" rev-parse refs/tags/seal/v1.1.0)"
    git clone -q --bare "$ORIGIN" "$clone"
    [ "$(git -C "$clone" cat-file -t seal/v1.1.0)" = tag ]
    [ "$(git -C "$clone" rev-parse 'seal/v1.1.0^{commit}')" = "$(commit_of v1.1.0)" ]
    [ "$(git -C "$clone" for-each-ref --format='%(contents:subject)' refs/tags/seal/v1.1.0)" = "$NAME v1.1.0" ]
    [ "$(git -C "$clone" for-each-ref --format='%(taggername) %(taggeremail)' refs/tags/seal/v1.1.0)" = \
        'Seal Test <seal-test@example.invalid>' ]
    run git -C "$clone" -c gpg.ssh.allowedSignersFile="$BATS_FILE_TMPDIR/allowed_signers" verify-tag seal/v1.1.0
    [ "$status" -eq 0 ] || { printf '%s\n' "$output" >&2; return 1; }
    [[ $output == *'Good "git" signature for maintainer'* ]]
    run grep -v '^gh api ' "$STUB_LOG"
    [ "$status" -eq 1 ]
}

@test "seal refuses a release that has its seal, and never moves a seal" {
    local before
    run_seal seal --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    before=$(git -C "$ORIGIN" rev-parse refs/tags/seal/v1.1.0)
    run_seal seal --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 1 ]
    has $'check\tFAIL\tunsealed\tseal/v1.1.0 exists'
    [ "$(git -C "$ORIGIN" rev-parse refs/tags/seal/v1.1.0)" = "$before" ]
    # A later release of the same commit counts its commits from that seal: none.
    release_ok 1.1.1
    run_seal check --repo "$SLUG" --version 1.1.1
    has $'fact\tbase\tseal/v1.1.0'
    [ "$(grep -c $'^fact\tsince\t' <<< "$output")" -eq 0 ]
}

@test "while the push runs, the mirror holds no seal, so no interruption can leave one there" {
    # The remote's hook looks into the tool's mirror during the push, then refuses it. git sets
    # GIT_DIR and the quarantine's object folders for a hook; they must not reach the mirror.
    printf '%s\n' '#!/bin/sh' \
        'unset GIT_DIR GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_QUARANTINE_PATH' \
        'cd "$SEAL_TEST_MIRROR" || exit 1' \
        'git --git-dir=. for-each-ref --format="%(refname)" refs/tags/seal/ > "$SEAL_TEST_SEEN"' \
        'exit 1' > "$ORIGIN/hooks/pre-receive"
    chmod +x "$ORIGIN/hooks/pre-receive"
    export SEAL_TEST_MIRROR=$SEAL_HOME/mirrors/$SLUG.git SEAL_TEST_SEEN=$BATS_TEST_TMPDIR/seen
    run_seal seal --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 1 ]
    [[ $stderr == *"the push of seal/v1.1.0 failed"* ]]
    [ -f "$SEAL_TEST_SEEN" ] || { printf 'the hook did not run\n' >&2; return 1; }
    [ ! -s "$SEAL_TEST_SEEN" ] || { printf 'the mirror held during the push: %s\n' "$(cat "$SEAL_TEST_SEEN")" >&2; return 1; }
    refute_sealed 1.1.0
}

# Outside Git Bash only: there a SIGINT to a process group does not reach git and its hook
# dependably. ci/test leaves the tag out; the test above proves the same without a signal.
# bats test_tags=posix-signals
@test "a push interrupted as by Ctrl-C leaves no seal, in the mirror or on the remote" {
    local pid dog rc=0
    # The remote's hook interrupts the tool's whole process group, as Ctrl-C at a credentials
    # prompt does, while the push waits for it. set -m gives the run its own group, and env
    # starts it with SIGINT at its default, as a terminal does: under bats --jobs the test
    # inherits SIGINT ignored, which no shell can undo. Nothing it starts keeps bats'
    # descriptors 3 and 4, and every process has an end of its own; a watchdog ends the run
    # after 60 seconds.
    printf '%s\n' '#!/bin/sh' 'kill -INT "-$(cat "$SEAL_TEST_GROUP")"' 'sleep 10' 'exit 1' \
        > "$ORIGIN/hooks/pre-receive"
    chmod +x "$ORIGIN/hooks/pre-receive"
    export SEAL_TEST_GROUP=$BATS_TEST_TMPDIR/group
    set -m
    env --default-signal=INT PATH="$REPO_ROOT/.github/standard/tests/stub-bin:$PATH" \
        bash "$REPO_ROOT/tools/release-seal" seal --repo "$SLUG" --version 1.1.0 --home "$SEAL_HOME" \
        < /dev/null > "$BATS_TEST_TMPDIR/out" 2> "$BATS_TEST_TMPDIR/err" 3>&- 4>&- &
    pid=$!
    set +m
    printf '%s\n' "$pid" > "$SEAL_TEST_GROUP"
    { sleep 60 && kill -KILL -- "-$pid"; } < /dev/null > /dev/null 2>&1 3>&- 4>&- &
    dog=$!
    wait "$pid" || rc=$?
    kill "$dog" 2> /dev/null || true
    [ "$rc" -ne 137 ] || { printf 'the interrupted seal run did not end within 60 seconds\n' >&2; return 1; }
    [ "$rc" -eq 130 ] || { printf 'exit %s\n' "$rc" >&2; cat "$BATS_TEST_TMPDIR/err" >&2; return 1; }
    refute_sealed 1.1.0
    rm "$ORIGIN/hooks/pre-receive"
    run_seal check --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    has $'check\tok\tunsealed\t'
}

@test "a wrong passphrase or a cancelled passphrase prompt seals and pushes nothing" {
    SEAL_TEST_PASS='not the passphrase' run_seal seal --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 1 ]
    [[ $stderr == *"the seal could not be signed"* ]]
    refute_sealed 1.1.0
    SEAL_TEST_CANCEL=1 run_seal seal --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 1 ]
    [[ $stderr == *"the seal could not be signed"* ]]
    [[ $stderr != *"$BATS_TEST_TMPDIR"* && $output != *"$BATS_TEST_TMPDIR"* ]]
    refute_sealed 1.1.0
}

# Stubs for the passphrase prompt of release-seal-askpass, with RELEASE_SEAL_ASKPASS unset so the
# tool runs the askpass beside it: uname -s answers $1, ksshaskpass types the test passphrase or exits
# 1 under SEAL_TEST_CANCEL, and on Windows powershell.exe does the same for the dialog, whose
# script cygpath names as W:/seal/release-seal.ps1. The stubs come first on PATH.
prompt_stubs() {
    stub_init
    mkstub uname << EOF
printf '%s\n' '$1'
EOF
    mkstub ksshaskpass << 'EOF'
[ -z "${SEAL_TEST_CANCEL:-}" ] || exit 1
printf '%s\n' "$SEAL_TEST_PASS"
EOF
    mkstub powershell.exe << 'EOF'
[ -z "${SEAL_TEST_CANCEL:-}" ] || exit 1
printf '%s\n' "$SEAL_TEST_PASS"
EOF
    mkstub cygpath << 'EOF'
printf 'W:/seal/%s\n' "${2##*/}"
EOF
    unset RELEASE_SEAL_ASKPASS
    PATH=$STUB_BIN:$PATH
}

# Run tools/release-seal-askpass under sh, as ssh-keygen does, with the prompt $1 and the PATH $2.
run_askpass() {
    run --separate-stderr env PATH="$2" "$(command -v sh)" "$REPO_ROOT/tools/release-seal-askpass" "$1"
}

@test "outside Windows, seal asks for the passphrase in KDE's ksshaskpass, with a prompt that names no key" {
    prompt_stubs Linux
    run_seal seal --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    has $'sealed\tseal/v1.1.0\t'"$(git -C "$ORIGIN" rev-parse refs/tags/seal/v1.1.0)"
    [ "$(grep -c '^ksshaskpass ' "$STUB_LOG")" -eq 1 ]
    grep -qi '^ksshaskpass .*passphrase' "$STUB_LOG"
    # A key file in the prompt would let ksshaskpass offer to keep the passphrase in KWallet.
    [ "$(grep -c -F -e "$BATS_FILE_TMPDIR" -e key "$STUB_LOG")" -eq 0 ]
    [ "$(grep -c -e '^powershell.exe' -e '^session-askpass' "$STUB_LOG")" -eq 0 ]
}

@test "seal never runs the SSH_ASKPASS of the session, and RELEASE_SEAL_ASKPASS names another prompt" {
    # SSH_ASKPASS names the session's askpass, which logs and refuses; the test askpass types.
    run_seal seal --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    has $'sealed\tseal/v1.1.0\t'
    [ "$(grep -c '^session-askpass' "$STUB_LOG")" -eq 0 ]
}

@test "seal stops before signing when RELEASE_SEAL_ASKPASS names no program" {
    RELEASE_SEAL_ASKPASS=$BATS_TEST_TMPDIR/no-such-prompt run_seal seal --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 2 ]
    [[ $stderr == *"no passphrase prompt: RELEASE_SEAL_ASKPASS names no program"* ]]
    refute_sealed 1.1.0
}

@test "a relative RELEASE_SEAL_ASKPASS counts from the folder the tool runs in" {
    cd "$BATS_TEST_TMPDIR"
    RELEASE_SEAL_ASKPASS=./askpass run_seal seal --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    has $'sealed\tseal/v1.1.0\t'
}

@test "seal stops before signing when the askpass beside the tool is missing" {
    local tool=$BATS_TEST_TMPDIR/install
    mkdir -p "$tool"
    cp "$REPO_ROOT/tools/release-seal" "$tool/release-seal"
    unset RELEASE_SEAL_ASKPASS
    run --separate-stderr env PATH="$REPO_ROOT/.github/standard/tests/stub-bin:$PATH" \
        bash "$tool/release-seal" seal --repo "$SLUG" --version 1.1.0 --home "$SEAL_HOME"
    [ "$status" -eq 2 ]
    [[ $stderr == *"no passphrase prompt: release-seal-askpass beside the tool is missing or not executable"* ]]
    refute_sealed 1.1.0
}

@test "outside Windows, a cancelled ksshaskpass prompt seals and pushes nothing" {
    prompt_stubs Linux
    SEAL_TEST_CANCEL=1 run_seal seal --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 1 ]
    [[ $stderr == *"the seal could not be signed"* ]]
    grep -q '^ksshaskpass ' "$STUB_LOG"
    refute_sealed 1.1.0
}

@test "outside Windows, the askpass without ksshaskpass says so, and seal pushes nothing" {
    local wrapper=$BATS_TEST_TMPDIR/askpass-no-kde
    prompt_stubs Linux
    rm "$STUB_BIN/ksshaskpass"
    run_askpass 'Enter passphrase: ' "$STUB_BIN"
    [ "$status" -eq 1 ]
    [ -z "$output" ]
    [ "$stderr" = "release-seal-askpass: no passphrase prompt: install KDE's ksshaskpass" ]
    # The same askpass under seal, where PATH holds no ksshaskpass, also not the system's.
    printf '#!/bin/sh\nPATH=%q exec %q %q "$@"\n' "$STUB_BIN" "$(command -v sh)" \
        "$REPO_ROOT/tools/release-seal-askpass" > "$wrapper"
    chmod +x "$wrapper"
    RELEASE_SEAL_ASKPASS=$wrapper run_seal seal --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 1 ]
    [[ $stderr == *"release-seal: release-seal-askpass: no passphrase prompt: install KDE's ksshaskpass"* ]]
    [[ $stderr == *"the seal could not be signed"* ]]
    refute_sealed 1.1.0
}

@test "on Windows, the askpass shows the dialog of release-seal.ps1 and passes its answer on" {
    prompt_stubs MINGW64_NT-10.0
    run_askpass 'Enter passphrase: ' "$PATH"
    [ "$status" -eq 0 ] || { printf '%s\n' "$stderr" >&2; return 1; }
    [ "$output" = "$PASS" ]
    grep -qxF 'powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File W:/seal/release-seal.ps1 -Askpass' \
        "$STUB_LOG"
    [ "$(grep -c '^ksshaskpass' "$STUB_LOG")" -eq 0 ]
    SEAL_TEST_CANCEL=1 run_askpass 'Enter passphrase: ' "$PATH"
    [ "$status" -eq 1 ]
    [ -z "$output" ]
}

@test "the askpass picks the prompt of the system it runs on" {
    prompt_stubs unused
    rm "$STUB_BIN/uname"
    run_askpass 'Enter passphrase: ' "$PATH"
    [ "$status" -eq 0 ] || { printf '%s\n' "$stderr" >&2; return 1; }
    [ "$output" = "$PASS" ]
    # Bash's own name for the system, apart from the uname the askpass reads.
    local dialog kde
    dialog=$(grep -c '^powershell.exe ' "$STUB_LOG") || true
    kde=$(grep -c '^ksshaskpass ' "$STUB_LOG") || true
    case $OSTYPE in
        msys* | cygwin*) [ "$dialog/$kde" = 1/0 ] ;;
        *) [ "$dialog/$kde" = 0/1 ] ;;
    esac
}

@test "seal refuses a seal that the allowed signers do not accept for maintainer, before the push" {
    printf 'maintainer namespaces="git" %s\n' "$(cat "$BATS_FILE_TMPDIR/other.pub")" \
        > "$BATS_TEST_TMPDIR/allowed_signers"
    write_seal_config "$BATS_TEST_TMPDIR/allowed_signers"
    run_seal seal --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 1 ]
    [[ $stderr == *"the new seal does not verify for maintainer against ALLOWED_SIGNERS"* ]]
    refute_sealed 1.1.0
}

@test "no hook runs in the mirror, and the tool runs only from a home outside every work tree" {
    local hook
    mkdir -p "$BATS_TEST_TMPDIR/hooks" "$BATS_TEST_TMPDIR/no-hooks"
    for hook in reference-transaction pre-push post-checkout; do
        printf '#!/bin/sh\ntouch "%s/hook-ran"\nexit 1\n' "$BATS_TEST_TMPDIR" > "$BATS_TEST_TMPDIR/hooks/$hook"
        chmod +x "$BATS_TEST_TMPDIR/hooks/$hook"
    done
    # The origin stands in for GitHub, which runs none of this machine's hooks.
    git -C "$ORIGIN" config core.hooksPath "$BATS_TEST_TMPDIR/no-hooks"
    git config --global core.hooksPath "$BATS_TEST_TMPDIR/hooks"
    run_seal seal --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    [ ! -e "$BATS_TEST_TMPDIR/hook-ran" ]
    git config --global --unset core.hooksPath
    git init -q "$BATS_TEST_TMPDIR/clone"
    mkdir -p "$BATS_TEST_TMPDIR/clone/seal"
    cp "$SEAL_HOME/config" "$BATS_TEST_TMPDIR/clone/seal/config"
    run --separate-stderr env PATH="$REPO_ROOT/.github/standard/tests/stub-bin:$PATH" \
        bash "$REPO_ROOT/tools/release-seal" check --repo "$SLUG" --version 1.1.0 --home "$BATS_TEST_TMPDIR/clone/seal"
    [ "$status" -eq 2 ]
    [[ $stderr == *"its home must be outside every git work tree"* ]]
}

@test "versions lists the published releases that are not pre-releases, newest first, with their seal" {
    : | gh_reply api --paginate "repos/$SLUG/releases?per_page=100" --jq "$JQ_TAGS"
    run_seal versions --repo "$SLUG"
    [ "$status" -eq 0 ] || { printf '%s\n' "$stderr" >&2; return 1; }
    [ -z "$output" ]
    printf 'v1.0.0\nv1.2.0\nnightly\nv1.1.0\nv1.1.1\n' |
        gh_reply api --paginate "repos/$SLUG/releases?per_page=100" --jq "$JQ_TAGS"
    run_seal seal --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    run_seal versions --repo "$SLUG"
    [ "$status" -eq 0 ] || { printf '%s\n' "$stderr" >&2; return 1; }
    [ "$output" = $'v1.2.0\tunsealed\nv1.1.1\tunsealed\nv1.1.0\tsealed\nv1.0.0\tunsealed' ]
}

@test "a tag that moved since the last fetch stops the tool" {
    run_seal check --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    git -C "$ORIGIN" tag -f v1.1.0 v1.0.0 > /dev/null
    run_seal check --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 2 ]
    [[ $stderr == *"a tag moved since the last fetch"* ]]
}

@test "a tag that moved stops the tool with its reason also when git speaks another language" {
    local real
    real=$(command -v git)
    # git as in another language: its messages are translated unless LC_ALL=C.
    stub_init
    mkstub git << EOF
[[ \${LC_ALL:-} != C ]] || exec '$real' "\$@"
err=\$(mktemp)
'$real' "\$@" 2> "\$err" && rc=0 || rc=\$?
sed 's/would clobber existing tag/wuerde ein bestehendes Tag ueberschreiben/' "\$err" >&2
rm -f "\$err"
exit "\$rc"
EOF
    run_seal check --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    git -C "$ORIGIN" tag -f v1.1.0 v1.0.0 > /dev/null
    LC_ALL=C.UTF-8 PATH=$STUB_BIN:$PATH run_seal check --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 2 ]
    [[ $stderr == *"a tag moved since the last fetch"* ]]
}

@test "the config's files may be named from the home, and the allowed signers may have CRLF line ends" {
    cp "$BATS_FILE_TMPDIR/key" "$SEAL_HOME/key"
    printf 'maintainer namespaces="git" %s\r\n' "$(cat "$BATS_FILE_TMPDIR/key.pub")" > "$SEAL_HOME/signers"
    printf 'SIGNING_KEY=key\r\nALLOWED_SIGNERS=signers\r\nGIT_BASE=%s\r\n' "$BATS_TEST_TMPDIR/remote" \
        > "$SEAL_HOME/config"
    run_seal seal --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 0 ] || { printf '%s\n%s\n' "$output" "$stderr" >&2; return 1; }
    has $'sealed\tseal/v1.1.0\t'
}

@test "the config needs SIGNING_KEY and ALLOWED_SIGNERS, and knows no other key" {
    printf 'SIGNING_KEY=%s\n' "$BATS_FILE_TMPDIR/key" > "$SEAL_HOME/config"
    run_seal check --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 2 ]
    [[ $stderr == *"ALLOWED_SIGNERS is missing"* ]]
    printf 'SIGNING_KEY=%s\nALLOWED_SIGNERS=%s\nBOGUS=1\n' "$BATS_FILE_TMPDIR/key" \
        "$BATS_FILE_TMPDIR/allowed_signers" > "$SEAL_HOME/config"
    run_seal check --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 2 ]
    [[ $stderr == *"the config line 3 is not a known KEY=value"* ]]
    [[ $stderr != *BOGUS* ]]
}

@test "the seal tool's three files are release assets of repo-standard, kept in its archive" {
    local file assets
    assets=" $(sh "$REPO_ROOT/.github/standard/bin/conf" --get RELEASE_ASSETS "$REPO_ROOT/.github/standard.conf") "
    for file in tools/release-seal tools/release-seal-askpass tools/release-seal.ps1; do
        [[ $assets == *" $file "* ]] || { printf '%s is no release asset\n' "$file" >&2; return 1; }
        git -C "$REPO_ROOT" ls-files --error-unmatch -- "$file" > /dev/null
        [ "$(git -C "$REPO_ROOT" check-attr export-ignore -- "$file" | awk '{ print $NF }')" != set ]
    done
}

@test "usage: a command, OWNER/NAME and, for check and seal, a version X.Y.Z" {
    run_seal
    [ "$status" -eq 64 ]
    run_seal check --repo not-a-slug --version 1.1.0
    [ "$status" -eq 64 ]
    run_seal check --repo "$OWNER/.." --version 1.1.0
    [ "$status" -eq 64 ]
    run_seal check --repo "$SLUG" --version 1.1
    [ "$status" -eq 64 ]
    run_seal seal --repo "$SLUG"
    [ "$status" -eq 64 ]
    run_seal versions --repo "$SLUG" --version 1.1.0
    [ "$status" -eq 64 ]
}

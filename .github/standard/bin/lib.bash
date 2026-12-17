# shellcheck shell=bash
# lib.bash of the repository standard's tools: the same file in every repository; never edit it
# here. The bash tools of .github/standard/bin source it; it runs nothing by itself.
#   say TEXT...           print "TOOL: TEXT" on stderr
#   error TEXT...         the same, as an error annotation (::error::) in Actions
#   die TEXT...           error TEXT, then exit 1
#   on_windows            true in Git Bash and the other Windows shells
#   win_path PATH         PATH as Windows writes it in Git Bash, unchanged elsewhere
#   mixed_path PATH       PATH with a drive letter and forward slashes in Git Bash (C:/...), which
#                         bash and PowerShell both read, so a hook of either kind gets it; unchanged
#                         elsewhere
#   has_hook NAME         true when ci/NAME or ci/NAME.ps1 exists
#   run_hook NAME ARGS... run ci/NAME, then ci/NAME.ps1, with ARGS (the ci/ interface)
#   version_lt A B        true when version A is lower than version B, both X.Y.Z
#   check_sums DIR        true when DIR/SHA256SUMS lists exactly the other files of DIR and
#                         matches them; else false after an error that names the problem
#   check_version_file FILE X.Y.Z
#                         true when FILE holds the bytes X.Y.Z, then at most one CR and one
#                         newline; else false after an error that names the problem and
#                         speaks of VERSION in the archive
#   extract ARCHIVE PATH  print the member PATH of a .zip or .tar.gz ARCHIVE; false with status 1
#                         and no word when ARCHIVE reads but holds no PATH; status 2 after an
#                         error "cannot read ARCHIVE: REASON" when ARCHIVE cannot be read
#   zip_list ZIP          print one line per entry of ZIP, from its central directory, with the
#                         fields apart by tabs: name, offset of the local header, method, flags,
#                         CRC-32 (8 hex digits), packed size, size, made by, modified (YYYY-MM-DD hh:mm:ss),
#                         internal and external attributes, extra field and comment (both in
#                         hex); then a last line "end COMMENT", the zip comment in hex. Status 2
#                         after an error that says why when ZIP cannot be read
#   zip_read ZIP LINE     print the member of ZIP that the line LINE of zip_list describes;
#                         status 2 after an error that says why when it cannot be read
#   json_value FILE KEY   print the value of KEY in a release JSON file with one key per line,
#                         without its quotes; false unless KEY is there exactly once
#   default_branch REMOTE print the ref of REMOTE's default branch: its HEAD as a clone records
#                         it, else main, else master; false when it has none of them
# TOOL is the name of the script that sources this file. The tools run from the top of the
# repository, where ci/ lives.

std_tool=${0##*/}

say() {
    printf '%s: %s\n' "$std_tool" "$*" >&2
}

error() {
    if [[ ${GITHUB_ACTIONS:-} == true ]]; then
        printf '::error::%s: %s\n' "$std_tool" "$*" >&2
    else
        say "$@"
    fi
}

die() {
    error "$@"
    exit 1
}

on_windows() {
    case $(uname -s) in
        MINGW* | MSYS* | CYGWIN*) return 0 ;;
        *) return 1 ;;
    esac
}

win_path() {
    if command -v cygpath > /dev/null 2>&1; then
        cygpath -w "$1"
    else
        printf '%s\n' "$1"
    fi
}

mixed_path() {
    if command -v cygpath > /dev/null 2>&1; then
        cygpath -m "$1"
    else
        printf '%s\n' "$1"
    fi
}

has_hook() {
    [[ -f ci/$1 || -f ci/$1.ps1 ]]
}

version_lt() {
    local -a first second
    IFS=. read -r -a first <<< "$1"
    IFS=. read -r -a second <<< "$2"
    if (( first[0] != second[0] )); then (( first[0] < second[0] )); return; fi
    if (( first[1] != second[1] )); then (( first[1] < second[1] )); return; fi
    (( first[2] < second[2] ))
}

check_sums() {
    local listed present file
    if [[ ! -f $1/SHA256SUMS ]]; then
        error "the assets have no SHA256SUMS"
        return 1
    fi
    listed=$(sed 's/^[^ ]* [ *]//' "$1/SHA256SUMS" | LC_ALL=C sort)
    present=$(for file in "$1"/*; do
        if [[ -f $file && ${file##*/} != SHA256SUMS ]]; then printf '%s\n' "${file##*/}"; fi
    done | LC_ALL=C sort)
    if [[ $listed != "$present" ]]; then
        error "SHA256SUMS must list exactly the assets"
        return 1
    fi
    if ! (cd "$1" && sha256sum --check --strict --quiet SHA256SUMS) > /dev/null 2>&1; then
        error "SHA256SUMS does not match the assets"
        return 1
    fi
}

check_version_file() {
    local got
    # The bytes as they are, so a blank line after the version counts as a second line.
    got=$(head -c 1024 "$1"; printf x)
    got=${got%x}
    got=${got%$'\n'}
    got=${got%$'\r'}
    if [[ $got == *[$'\r\n']* ]]; then
        error "VERSION in the archive holds more than one line"
        return 1
    fi
    if [[ $got != "$2" ]]; then
        # Shown short and harmless: the text goes into an Actions annotation.
        got=${got//[^0-9A-Za-z.-]/?}
        got=${got:0:40}
        error "VERSION in the archive says ${got:-nothing}, not $2"
        return 1
    fi
}

# The zip reader. Git for Windows dropped unzip in 2026, so the tools read a zip with programs that
# Git Bash and Linux both have: tail and head cut the bytes out, od shows them as numbers to awk,
# and gzip inflates. A zip member is raw deflate data, which becomes a gzip stream with a header in
# front and its CRC-32 and size behind, so gzip checks both. It reads what git archive writes:
# deflated or stored members, on one disk, without zip64 or encryption.

# Print the bytes of the file $1 from the offset $2, $3 of them. tail may die of SIGPIPE once head
# has them all; a file too short shows as fewer bytes, which the callers count.
zip_cut() {
    { tail -c "+$(( $2 + 1 ))" "$1" || :; } | head -c "$3"
}

# The same bytes as decimal numbers.
zip_bytes() {
    zip_cut "$@" | od -An -v -tu1
}

# Print the number $1 as $2 bytes, the lowest first, as a zip and gzip write it.
zip_le() {
    local value=$1 count=$2 out='' byte
    while (( count-- )); do
        printf -v byte '\\0%03o' $(( value & 255 ))
        out+=$byte
        value=$(( value >> 8 ))
    done
    printf '%b' "$out"
}

zip_list() {
    local zip=$1 size tail_size out back entries cd_size cd_offset comment
    if [[ ! -f $zip || ! -r $zip ]]; then
        error "cannot read ${zip##*/}: it is no file that can be read"
        return 2
    fi
    size=$(wc -c < "$zip")
    tail_size=$(( size < 65557 ? size : 65557 ))
    # The end record: 22 bytes and a comment of up to 65535, the last thing in the file.
    out=$(zip_bytes "$zip" $(( size - tail_size )) "$tail_size" | LC_ALL=C awk '
        function u16(p) { return b[p] + 256 * b[p + 1] }
        function u32(p) { return u16(p) + 65536 * u16(p + 2) }
        { for (i = 1; i <= NF; i++) b[n++] = $i }
        END {
            for (i = n - 22; i >= 0; i--)
                if (b[i] == 80 && b[i + 1] == 75 && b[i + 2] == 5 && b[i + 3] == 6 && i + 22 + u16(i + 20) == n)
                    break
            if (i < 0) { print "it has no end record of a zip: it is cut short, or no zip"; exit 1 }
            if (u16(i + 8) == 65535 || u16(i + 10) == 65535 || u32(i + 12) == 4294967295 || u32(i + 16) == 4294967295) {
                print "a zip64 archive, which the release tools do not read"; exit 1
            }
            if (u16(i + 4) != 0 || u16(i + 6) != 0 || u16(i + 8) != u16(i + 10)) {
                print "a zip split over several disks, which the release tools do not read"; exit 1
            }
            comment = ""
            for (k = i + 22; k < n; k++) comment = comment sprintf("%02x", b[k])
            print n - i, u16(i + 10), u32(i + 12), u32(i + 16), comment
        }') || { error "cannot read ${zip##*/}: $out"; return 2; }
    read -r back entries cd_size cd_offset comment <<< "$out"
    if (( cd_offset + cd_size > size - back )); then
        error "cannot read ${zip##*/}: its central directory runs past its end record"
        return 2
    fi
    out=$(zip_bytes "$zip" "$cd_offset" "$cd_size" | LC_ALL=C awk -v size="$cd_size" -v count="$entries" '
        function u16(p) { return b[p] + 256 * b[p + 1] }
        function u32(p) { return u16(p) + 65536 * u16(p + 2) }
        function hex(p, len,   s, k) { s = ""; for (k = 0; k < len; k++) s = s sprintf("%02x", b[p + k]); return s }
        function fail(why) { print why; exit 1 }
        { for (i = 1; i <= NF; i++) b[n++] = $i }
        END {
            if (n != size) fail("its central directory is cut short")
            for (p = 0; p < n; p = q + extra + note) {
                e++
                if (p + 46 > n || b[p] != 80 || b[p + 1] != 75 || b[p + 2] != 1 || b[p + 3] != 2)
                    fail("entry " e " of its central directory is broken")
                len = u16(p + 28); extra = u16(p + 30); note = u16(p + 32); q = p + 46 + len
                if (len == 0 || q + extra + note > n) fail("entry " e " of its central directory is broken")
                if (u32(p + 20) == 4294967295 || u32(p + 24) == 4294967295 || u32(p + 42) == 4294967295)
                    fail("a zip64 archive, which the release tools do not read")
                if (u16(p + 34) != 0) fail("a zip split over several disks, which the release tools do not read")
                name = ""
                for (k = p + 46; k < q; k++) {
                    if (b[k] < 32 || b[k] == 127) fail("the name of entry " e " holds a control character")
                    name = name sprintf("%c", b[k])
                }
                t = u16(p + 12); d = u16(p + 14)
                # %.0f, not %d: some awks print no number of 2^31 or more with %d.
                lines = lines sprintf("%s\t%.0f\t%d\t%d\t%02x%02x%02x%02x\t%.0f\t%.0f\t%d\t%04d-%02d-%02d %02d:%02d:%02d\t%d\t%.0f\t%s\t%s\n",
                    name, u32(p + 42), u16(p + 10), u16(p + 8), b[p + 19], b[p + 18], b[p + 17], b[p + 16],
                    u32(p + 20), u32(p + 24), u16(p + 4),
                    1980 + int(d / 512), int(d / 32) % 16, d % 32, int(t / 2048), int(t / 32) % 64, t % 32 * 2,
                    u16(p + 36), u32(p + 38), hex(q, extra), hex(q + extra, note))
            }
            if (e != count) fail("its central directory lists " e " entries, its end record " count)
            printf "%s", lines
        }') || { error "cannot read ${zip##*/}: $out"; return 2; }
    [[ -z $out ]] || printf '%s\n' "$out"
    printf 'end %s\n' "$comment"
}

zip_read() {
    local zip=$1 name offset method flags crc packed unpacked at left block
    local -a fields
    IFS=$'\t' read -r name offset method flags crc packed unpacked _ <<< "$2"
    if (( flags & 1 )); then
        error "cannot read ${zip##*/}: $name is encrypted"
        return 2
    fi
    if (( method != 0 && method != 8 )); then
        error "cannot read ${zip##*/}: $name is packed with method $method, which the release tools do not read"
        return 2
    fi
    if (( method == 0 && packed != unpacked )); then
        error "cannot read ${zip##*/}: $name is stored, but its packed size and its size differ"
        return 2
    fi
    # od writes 16 numbers a line; -d '' reads them all.
    read -r -d '' -a fields < <(zip_bytes "$zip" "$offset" 30) || :
    if [[ ${fields[*]:0:4} != '80 75 3 4' || ${#fields[@]} -ne 30 ]]; then
        error "cannot read ${zip##*/}: the local header of $name is missing"
        return 2
    fi
    # The data follows the header, the name and the extra field, whose lengths the header gives.
    # head stops the output at the size the central directory gives; gzip, the second command,
    # fails on more, as on a wrong CRC-32 or size.
    at=$(( offset + 30 + fields[26] + 256 * fields[27] + fields[28] + 256 * fields[29] ))
    if {
        printf '\037\213\010\000\000\000\000\000\000\377'
        if (( method == 8 )); then
            zip_cut "$zip" "$at" "$packed"
        else
            # Stored bytes go into deflate's stored blocks of at most 65535 bytes, so gzip checks
            # them too; the last block, even an empty one, carries the final bit.
            left=$packed
            while :; do
                block=$(( left < 65535 ? left : 65535 ))
                left=$(( left - block ))
                zip_le $(( left == 0 )) 1
                zip_le "$block" 2
                zip_le $(( block ^ 65535 )) 2
                (( block == 0 )) || zip_cut "$zip" "$at" "$block"
                at=$(( at + block ))
                (( left > 0 )) || break
            done
        fi
        zip_le $(( 16#$crc )) 4
        zip_le "$unpacked" 4
    } | gzip -dc 2> /dev/null | head -c "$unpacked"; (( PIPESTATUS[1] == 0 )); then
        return 0
    fi
    error "cannot read ${zip##*/}: $name does not unpack to its CRC-32 and size"
    return 2
}

# tar reads the archive on stdin, so it never takes a path with a colon for a remote tape host.
extract() {
    local list line reason
    case $1 in
        *.zip)
            list=$(zip_list "$1") || return 2
            line=$(want=$2 LC_ALL=C awk -F '\t' '$1 "" == ENVIRON["want"] "" && NF > 2 { print; exit }' <<< "$list")
            [[ -n $line ]] || return 1
            zip_read "$1" "$line"
            ;;
        *)
            if ! list=$(tar -tzf - --quoting-style=literal < "$1" 2>&1); then
                # tar lists the members before the damage; the reason is its or gzip's first word.
                reason=$(grep -m 1 -E '^(gzip|tar): ' <<< "$list" || :)
                error "cannot read ${1##*/}: ${reason:-tar cannot list it}"
                return 2
            fi
            LC_ALL=C grep -q -x -F -- "$2" <<< "$list" || return 1
            tar -xzOf - -- "$2" < "$1" || { error "cannot read ${1##*/}: tar cannot unpack $2"; return 2; }
            ;;
    esac
}

json_value() {
    local value
    value=$(sed -n 's/^[[:space:]]*"'"$2"'"[[:space:]]*:[[:space:]]*"\{0,1\}\([^",]*\)"\{0,1\}[[:space:]]*,\{0,1\}[[:space:]]*$/\1/p' \
        "$1" | tr -d '\r') || return 1
    [[ -n $value && $value != *$'\n'* ]] || return 1
    printf '%s\n' "$value"
}

# Run ci/NAME with ARGS when it exists, then ci/NAME.ps1 with ARGS under Windows PowerShell 5.1,
# as the ci/ interface sets it: -NoProfile -ExecutionPolicy Bypass, with TEMP and TMP set to
# RUNNER_TEMP.
# Return the first failing status, or 0. Off Windows, a ci/NAME.ps1 ends the tool with an error.
# POWERSHELL names the PowerShell to run (default powershell.exe).
run_hook() {
    local name=$1 temp
    shift
    if [[ -f ci/$name ]]; then
        "./ci/$name" "$@" || return
    fi
    if [[ -f ci/$name.ps1 ]]; then
        on_windows || die "ci/$name.ps1 needs Windows PowerShell 5.1, which runs on Windows only"
        temp=$(win_path "${RUNNER_TEMP:-${TMPDIR:-/tmp}}")
        TEMP=$temp TMP=$temp "${POWERSHELL:-powershell.exe}" -NoProfile -ExecutionPolicy Bypass \
            -File "$(win_path "ci/$name.ps1")" "$@" || return
    fi
}

default_branch() {
    local ref
    for ref in "$(git symbolic-ref --quiet "refs/remotes/$1/HEAD" 2> /dev/null || true)" \
        "refs/remotes/$1/main" "refs/remotes/$1/master"; do
        if [[ -n $ref ]] && git rev-parse --verify --quiet "$ref^{commit}" > /dev/null; then
            printf '%s\n' "$ref"
            return 0
        fi
    done
    return 1
}

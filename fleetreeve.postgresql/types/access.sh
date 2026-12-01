#!/bin/sh
# fleetreeve.postgresql.access: one resource per server; the title is not used.
#
# Called as `access.sh check` and `apply`. check prints one line per
# difference and nothing when the block is as declared.
#
# The lines are kept as one marked block at the top of pg_hba.conf,
# wherever the distribution keeps that file. PostgreSQL uses the first
# line that fits a connection, so these go before the distribution's
# own, which stay as they are below.
#
# With ensure absent the block is taken out again, markers and all, which
# is also what happens when the resource leaves a host's configuration.
set -eu
ensure=${FLEETREEVE_PARAM_ENSURE:-present}
rules=${FLEETREEVE_PARAM_RULES:-}
case $ensure in present|absent) ;; *) echo "ensure must be present or absent, not $ensure" >&2; exit 2 ;; esac
case ${1:-} in check|apply) ;; *) echo "unknown operation: ${1:-}" >&2; exit 2 ;; esac

# psql as the database administrator. It is given nothing of root's:
# an empty environment, as what the postgres user runs it can also read.
sql() { env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C runuser -u postgres -- psql -X -At -q -v ON_ERROR_STOP=1 "$@" postgres; }
# Is there a server to ask? Not before the package is installed and the
# service started, which on a first run - and in any dry run - is later.
ready() { command -v psql >/dev/null 2>&1 && sql -c "select 1" >/dev/null 2>&1; }
# A text as an SQL literal.
lit() { printf "'%s'" "$(printf '%s' "$1" | sed "s/'/''/g")"; }

if ! ready; then
    case $1 in
    check) [ "$ensure" = absent ] || echo "access rules: unknown (PostgreSQL is not running yet) -> $(printf '%s\n' "$rules" | grep -c .) line(s)"; exit 0 ;;
    *) echo "PostgreSQL is not running" >&2; exit 1 ;;
    esac
fi

file=$(sql -c "show hba_file")
want=$(printf '%s\n' "$rules" | sed '/^[[:space:]]*$/d')

command -v setsid >/dev/null 2>&1 || { echo "setsid is not installed (package util-linux)" >&2; exit 1; }

# pg_hba.conf is in a directory that belongs to the postgres user, who
# can put a symbolic link anywhere in it. Root must therefore not read
# or write there by name: a link named like the copy made below would
# have root overwrite whatever it points to. Everything that touches the
# file runs as postgres itself - whose file it is - with nothing of
# root's: an empty environment and no terminal. The path arrives as $1.
as_postgres() {
    setsid -w env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C \
        runuser -u postgres -- /bin/sh -c "$1" sh "$file"
}

# The lines between the markers, as they stand in the file.
have() {
    as_postgres 'sed -n "/^# >>> managed by fleetreeve/,/^# <<< managed by fleetreeve/p" "$1" | sed "1d;\$d"' </dev/null
}

if [ "$ensure" = absent ]; then
    # Is the block there at all? An empty one counts.
    # shellcheck disable=SC2016
    marked=$(as_postgres 'grep -c "^# >>> managed by fleetreeve" "$1" || true' </dev/null)
    case $1 in
    check)
        [ "${marked:-0}" = 0 ] || echo "access rules: $(have | grep -c . || true) line(s) -> none (the block is taken out)"
        ;;
    apply)
        [ "${marked:-0}" != 0 ] || exit 0
        # Taking lines of ours out leaves the file as the distribution
        # (or you) wrote it, so there is nothing for PostgreSQL to refuse.
        # shellcheck disable=SC2016
        as_postgres '
            set -e
            umask 077
            tmp=$(mktemp "$1.fleetreeve-XXXXXX")
            sed "/^# >>> managed by fleetreeve/,/^# <<< managed by fleetreeve/d" "$1" > "$tmp"
            chmod --reference="$1" "$tmp"
            mv -f "$tmp" "$1"
        ' </dev/null
        sql -c "select pg_reload_conf()" >/dev/null
        ;;
    esac
    exit 0
fi

case $1 in
check)
    now=$(have)
    if [ "$now" != "$want" ]; then
        echo "access rules: $(printf '%s\n' "$now" | grep -c . || true) -> $(printf '%s\n' "$want" | grep -c . || true) line(s)"
    fi
    ;;
apply)
    # The new block arrives on standard input; the rest of the file is
    # kept as it is. A copy of the old file stays next to it until
    # PostgreSQL has accepted the new one.
    # shellcheck disable=SC2016  # expanded by the shell that runs as postgres
    { [ -z "$want" ] || printf '%s\n' "$want"; } | as_postgres '
        set -e
        umask 077
        tmp=$(mktemp "$1.fleetreeve-XXXXXX")
        {
            echo "# >>> managed by fleetreeve (fleetreeve.postgresql.access): changes made in this block are put back"
            cat
            echo "# <<< managed by fleetreeve"
            sed "/^# >>> managed by fleetreeve/,/^# <<< managed by fleetreeve/d" "$1"
        } > "$tmp"
        chmod --reference="$1" "$tmp"
        old=$(mktemp "$1.before-fleetreeve-XXXXXX")
        cat "$1" > "$old"
        mv -f "$tmp" "$1"
        rm -f "$1.before-fleetreeve"
        mv -f "$old" "$1.before-fleetreeve"
    '
    sql -c "select pg_reload_conf()" >/dev/null
    # PostgreSQL reads the file and says which lines it could not use. With
    # one of those the old file goes back, so nobody is shut out by a slip.
    bad=$(sql -c "select line_number || ': ' || error from pg_hba_file_rules where error is not null")
    if [ -n "$bad" ]; then
        # shellcheck disable=SC2016
        as_postgres 'set -e; tmp=$(mktemp "$1.fleetreeve-XXXXXX"); cat "$1.before-fleetreeve" > "$tmp"; chmod --reference="$1" "$tmp"; mv -f "$tmp" "$1"; rm -f "$1.before-fleetreeve"' </dev/null
        sql -c "select pg_reload_conf()" >/dev/null
        echo "PostgreSQL refuses the rules, and the file is as it was: $bad" >&2
        exit 1
    fi
    # shellcheck disable=SC2016
    as_postgres 'rm -f "$1.before-fleetreeve"' </dev/null
    ;;
*) echo "unknown operation: $1" >&2; exit 2 ;;
esac

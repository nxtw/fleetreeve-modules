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
set -eu
rules=${FLEETREEVE_PARAM_RULES:-}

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
    check) echo "access rules: unknown (PostgreSQL is not running yet) -> $(printf '%s\n' "$rules" | grep -c .) line(s)"; exit 0 ;;
    *) echo "PostgreSQL is not running" >&2; exit 1 ;;
    esac
fi

file=$(sql -c "show hba_file")
begin="# >>> managed by fleetreeve (fleetreeve.postgresql.access): changes made in this block are put back"
end="# <<< managed by fleetreeve"
want=$(printf '%s\n' "$rules" | sed '/^[[:space:]]*$/d')
have() { sed -n "/^# >>> managed by fleetreeve/,/^# <<< managed by fleetreeve/p" "$file" | sed '1d;$d'; }

case $1 in
check)
    if [ "$(have)" != "$want" ]; then
        echo "access rules: $(have | grep -c . || true) -> $(printf '%s\n' "$want" | grep -c . || true) line(s)"
    fi
    ;;
apply)
    tmp=$(mktemp "$file.fleetreeve-XXXXXX")
    trap 'rm -f "$tmp"' EXIT
    { printf '%s\n' "$begin"; [ -z "$want" ] || printf '%s\n' "$want"; printf '%s\n' "$end"
      sed "/^# >>> managed by fleetreeve/,/^# <<< managed by fleetreeve/d" "$file"; } > "$tmp"
    chown --reference="$file" "$tmp"; chmod --reference="$file" "$tmp"
    if command -v restorecon >/dev/null 2>&1; then restorecon "$tmp" 2>/dev/null || true; fi
    cp -p "$file" "$file.before-fleetreeve"
    mv -f "$tmp" "$file"
    trap - EXIT
    sql -c "select pg_reload_conf()" >/dev/null
    # PostgreSQL reads the file and says which lines it could not use. With
    # one of those the old file goes back, so nobody is shut out by a slip.
    bad=$(sql -c "select line_number || ': ' || error from pg_hba_file_rules where error is not null")
    if [ -n "$bad" ]; then
        mv -f "$file.before-fleetreeve" "$file"
        sql -c "select pg_reload_conf()" >/dev/null
        echo "PostgreSQL refuses the rules, and the file is as it was: $bad" >&2
        exit 1
    fi
    rm -f "$file.before-fleetreeve"
    ;;
*) echo "unknown operation: $1" >&2; exit 2 ;;
esac

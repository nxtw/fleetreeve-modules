#!/bin/sh
# fleetreeve.postgresql.database: the title is the database's name.
#
# Called as `database.sh check` and `apply`. check prints one line per
# difference and nothing when the database is as declared.
set -eu
name=$FLEETREEVE_TITLE
ensure=${FLEETREEVE_PARAM_ENSURE:-present}
owner=${FLEETREEVE_PARAM_OWNER:-}
case $name in ''|[!a-z_]*|*[!a-z0-9_]*) echo "not a database name (lower-case letters, digits and _): $name" >&2; exit 2 ;; esac
case $owner in *[!a-z0-9_]*) echo "not a role name: $owner" >&2; exit 2 ;; esac
case $ensure in present|absent) ;; *) echo "ensure must be present or absent, not $ensure" >&2; exit 2 ;; esac
case $name in postgres|template0|template1) echo "$name is the server's own database: leave it to the server" >&2; exit 2 ;; esac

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
    check) [ "$ensure" = absent ] || echo "database: unknown (PostgreSQL is not running yet) -> present"; exit 0 ;;
    *) echo "PostgreSQL is not running" >&2; exit 1 ;;
    esac
fi

exists() { [ -n "$(sql -c "select 1 from pg_database where datname = $(lit "$name")")" ]; }
owned_by() { sql -c "select r.rolname from pg_database d join pg_roles r on r.oid = d.datdba where d.datname = $(lit "$name")"; }

case $1 in
check)
    if [ "$ensure" = absent ]; then
        ! exists || echo "database: present -> absent (dropped, with everything in it)"
    elif ! exists; then
        echo "database: absent -> present"
    elif [ -n "$owner" ] && [ "$(owned_by)" != "$owner" ]; then
        echo "owner: $(owned_by) -> $owner"
    fi
    ;;
apply)
    if [ "$ensure" = absent ]; then
        ! exists || sql -c "drop database \"$name\"" >/dev/null
        exit 0
    fi
    if ! exists; then
        if [ -n "$owner" ]; then sql -c "create database \"$name\" owner \"$owner\"" >/dev/null
        else sql -c "create database \"$name\"" >/dev/null; fi
    elif [ -n "$owner" ] && [ "$(owned_by)" != "$owner" ]; then
        sql -c "alter database \"$name\" owner to \"$owner\"" >/dev/null
    fi
    ;;
*) echo "unknown operation: $1" >&2; exit 2 ;;
esac

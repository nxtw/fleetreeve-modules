#!/bin/sh
# fleetreeve.postgresql.setting: the title is the setting's name.
#
# Called as `setting.sh check` and `apply`. check prints one line per
# difference and nothing when the setting is as declared.
#
# Settings are made with ALTER SYSTEM, which PostgreSQL keeps in
# postgresql.auto.conf in its data directory: the same on every
# distribution and version, and never in the way of the distribution's
# own postgresql.conf. What is compared is what stands in that file, as
# it was written - not the running value, which PostgreSQL shows in
# units of its own choosing.
set -eu
name=$FLEETREEVE_TITLE
value=${FLEETREEVE_PARAM_VALUE:-}
ensure=${FLEETREEVE_PARAM_ENSURE:-present}
case $name in ''|*[!a-z0-9_.]*) echo "not the name of a setting: $name" >&2; exit 2 ;; esac
case $ensure in present|absent) ;; *) echo "ensure must be present or absent, not $ensure" >&2; exit 2 ;; esac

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
    check) [ "$ensure" = absent ] || echo "$name: unknown (PostgreSQL is not running yet) -> $value"; exit 0 ;;
    *) echo "PostgreSQL is not running" >&2; exit 1 ;;
    esac
fi

# "<value>" as ALTER SYSTEM last set it, or nothing.
have() { sql -c "select setting from pg_file_settings where name = $(lit "$name") and sourcefile like '%postgresql.auto.conf' order by seqno desc limit 1"; }
is_set() { [ -n "$(sql -c "select 1 from pg_file_settings where name = $(lit "$name") and sourcefile like '%postgresql.auto.conf' limit 1")" ]; }

case $1 in
check)
    if [ "$ensure" = absent ]; then
        ! is_set || echo "$name: $(have) -> the server's default"
    elif ! is_set; then
        echo "$name: the server's default -> $value"
    elif [ "$(have)" != "$value" ]; then
        echo "$name: $(have) -> $value"
    fi
    ;;
apply)
    if [ "$ensure" = absent ]; then
        sql -c "alter system reset \"$name\"" >/dev/null
    else
        # A name PostgreSQL does not know, or a value it refuses, fails here
        # with its own message and changes nothing.
        sql -c "alter system set \"$name\" = $(lit "$value")" >/dev/null
    fi
    sql -c "select pg_reload_conf()" >/dev/null
    ;;
*) echo "unknown operation: $1" >&2; exit 2 ;;
esac

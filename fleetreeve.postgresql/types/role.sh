#!/bin/sh
# fleetreeve.postgresql.role: the title is the role's name.
#
# Called as `role.sh check` and `apply`. check prints one line per
# difference and nothing when the role is as declared.
#
# PostgreSQL keeps a password as a salted hash, which cannot be compared
# with the password declared. So what was last set is remembered here,
# as a hash in a file only root can read, and the password is set again
# when the declared one no longer matches that. A password changed by
# hand in the database is therefore not noticed.
set -eu
name=$FLEETREEVE_TITLE
ensure=${FLEETREEVE_PARAM_ENSURE:-present}
password=${FLEETREEVE_PARAM_PASSWORD:-}
login=${FLEETREEVE_PARAM_LOGIN:-true}
superuser=${FLEETREEVE_PARAM_SUPERUSER:-false}
createdb=${FLEETREEVE_PARAM_CREATEDB:-false}
case $name in ''|[!a-z_]*|*[!a-z0-9_]*) echo "not a role name (lower-case letters, digits and _): $name" >&2; exit 2 ;; esac
case $ensure in present|absent) ;; *) echo "ensure must be present or absent, not $ensure" >&2; exit 2 ;; esac
[ "$name" != postgres ] || { echo "postgres is the server's own role: leave it to the server" >&2; exit 2; }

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
    check) [ "$ensure" = absent ] || echo "role: unknown (PostgreSQL is not running yet) -> present"; exit 0 ;;
    *) echo "PostgreSQL is not running" >&2; exit 1 ;;
    esac
fi

memo=/var/lib/fleetreeve/postgresql/role-$name
mark() { printf '%s' "$name:$password" | sha256sum | cut -d' ' -f1; }
exists() { [ -n "$(sql -c "select 1 from pg_roles where rolname = $(lit "$name")")" ]; }
# "t t f" for login, superuser, createdb.
attrs() { sql -F ' ' -c "select rolcanlogin, rolsuper, rolcreatedb from pg_roles where rolname = $(lit "$name")"; }
tf() { if [ "$1" = true ]; then echo t; else echo f; fi; }
want="$(tf "$login") $(tf "$superuser") $(tf "$createdb")"
password_set() { [ -f "$memo" ] && [ "$(cat "$memo")" = "$(mark)" ]; }
flag() { if [ "$2" = true ]; then echo "$1"; else echo "NO$1"; fi; }

case $1 in
check)
    if [ "$ensure" = absent ]; then
        ! exists || echo "role: present -> absent"
    elif ! exists; then
        echo "role: absent -> present"
    else
        [ "$(attrs)" = "$want" ] || echo "rights (login, superuser, createdb): $(attrs) -> $want"
        password_set || echo "password: (another) -> (the one given)"
    fi
    ;;
apply)
    if [ "$ensure" = absent ]; then
        ! exists || sql -c "drop role \"$name\"" >/dev/null
        rm -f "$memo"
        exit 0
    fi
    exists || sql -c "create role \"$name\"" >/dev/null
    sql -c "alter role \"$name\" $(flag LOGIN "$login") $(flag SUPERUSER "$superuser") $(flag CREATEDB "$createdb")" >/dev/null
    if ! password_set; then
        # On standard input, not as an argument: arguments are for all to see.
        if [ -n "$password" ]; then
            printf 'alter role "%s" password %s;\n' "$name" "$(lit "$password")" | sql >/dev/null
        else
            sql -c "alter role \"$name\" password null" >/dev/null
        fi
        ( umask 077; mkdir -p "$(dirname "$memo")"; mark > "$memo" )
    fi
    ;;
*) echo "unknown operation: $1" >&2; exit 2 ;;
esac

#!/bin/sh
# fleetreeve.ufw.port: the title is <port>/<protocol>, e.g. 8080/tcp; a range
# is written 6000:6007/tcp.
#
# Called as `port.sh check` and `port.sh apply`. check prints one line per
# difference and nothing when the port is as declared; it changes nothing.
#
# ufw keeps its rules whether or not the firewall is switched on, and
# `ufw show added` lists them as the commands that made them. That is
# what is compared here, so a rule can be put in place before the
# firewall is enabled.
set -eu
title=$FLEETREEVE_TITLE
want=${FLEETREEVE_PARAM_ENSURE:-open}
from=${FLEETREEVE_PARAM_FROM:-}

case $want in open|closed) ;; *) echo "ensure must be open or closed, not $want" >&2; exit 2 ;; esac
case $title in
    *[!0-9:/a-z]*|*/*/*) echo "the title must be <port>/<protocol>, like 8080/tcp; got $title" >&2; exit 2 ;;
    */tcp|*/udp) ;;
    *) echo "the title must be <port>/<protocol>, like 8080/tcp; got $title" >&2; exit 2 ;;
esac
case $from in *[!0-9a-fA-F:./]*) echo "from must be an address or a network, like 10.0.0.0/8; got $from" >&2; exit 2 ;; esac
port=${title%/*}
proto=${title#*/}

# The rule, as ufw takes it and as ufw lists it.
if [ -n "$from" ]; then
    rule="allow from $from to any port $port proto $proto"
else
    rule="allow $title"
fi

if ! command -v ufw >/dev/null 2>&1; then
    case $1 in
    check) [ "$want" = closed ] || echo "rule: unknown (ufw is not installed yet) -> open"; exit 0 ;;
    *) echo "ufw is not installed" >&2; exit 1 ;;
    esac
fi

state() { if ufw show added 2>/dev/null | grep -qxF "ufw $rule"; then echo open; else echo closed; fi; }

case $1 in
check)
    have=$(state)
    [ "$have" = "$want" ] || echo "rule: $have -> $want"
    ;;
apply)
    if [ "$(state)" != "$want" ]; then
        # shellcheck disable=SC2086  # the rule is several words on purpose
        if [ "$want" = open ]; then ufw $rule >/dev/null; else ufw delete $rule >/dev/null; fi
    fi
    ;;
*)
    echo "unknown operation: $1" >&2
    exit 2
    ;;
esac

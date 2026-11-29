#!/bin/sh
# fleetreeve.acme.certificate: the title is the certificate's name, which
# is the directory it gets under /etc/letsencrypt/live.
#
# Called as `certificate.sh check` and `apply`. check prints one line per
# difference and nothing when the certificate is as declared; it changes
# nothing.
#
# Renewing is certbot's own business: its timer renews what is due. This
# looks after the rest - that the certificate exists, is for the names
# declared, tells the right program when it is new - and steps in when
# a certificate is about to run out all the same, as on a host that was
# off for weeks.
set -eu
name=$FLEETREEVE_TITLE
ensure=${FLEETREEVE_PARAM_ENSURE:-present}
domains=${FLEETREEVE_PARAM_DOMAINS:-}
email=${FLEETREEVE_PARAM_EMAIL:-}
method=${FLEETREEVE_PARAM_METHOD:-standalone}
webroot=${FLEETREEVE_PARAM_WEBROOT:-}
reload=${FLEETREEVE_PARAM_RELOAD:-}
server=${FLEETREEVE_PARAM_SERVER:-}

case $name in ''|.*|*[!A-Za-z0-9._-]*) echo "not a name for a certificate (letters, digits, . _ -): $name" >&2; exit 2 ;; esac
case $ensure in present|absent) ;; *) echo "ensure must be present or absent, not $ensure" >&2; exit 2 ;; esac
live=/etc/letsencrypt/live/$name
conf=/etc/letsencrypt/renewal/$name.conf

if ! command -v certbot >/dev/null 2>&1; then
    case $1 in
    check) [ "$ensure" = absent ] || echo "certificate: unknown (certbot is not installed yet) -> issued"; exit 0 ;;
    *) echo "certbot is not installed" >&2; exit 1 ;;
    esac
fi

if [ "$ensure" = absent ]; then
    case $1 in
    check) [ ! -e "$conf" ] && [ ! -e "$live" ] || echo "certificate: present -> deleted" ;;
    apply) [ ! -e "$conf" ] || certbot delete --non-interactive --cert-name "$name" >/dev/null 2>&1 ;;
    esac
    exit 0
fi

want=$(printf '%s\n' "$domains" | sed '/^[[:space:]]*$/d')
[ -n "$want" ] || { echo "give the names the certificate is for as domains" >&2; exit 2; }
printf '%s\n' "$want" | while read -r d; do
    case $d in *[!A-Za-z0-9.*-]*|.*|*..*) echo "not a host name: $d" >&2; exit 2 ;; esac
done
case $email in *@*.*) ;; *) echo "email must be an address, to receive the authority's notices; got '$email'" >&2; exit 2 ;; esac
case $method in
    standalone) ;;
    webroot) case $webroot in /*) ;; *) echo "with method webroot, give the directory as webroot (a full path)" >&2; exit 2 ;; esac ;;
    *) echo "method must be standalone or webroot, not $method" >&2; exit 2 ;;
esac

sorted() { sort -u | tr '\n' ' ' | sed 's/ $//'; }
# The names in the certificate that is there.
have_names() { openssl x509 -in "$live/cert.pem" -noout -ext subjectAltName 2>/dev/null | tr ',' '\n' | sed -n 's/^ *DNS://p' | sorted; }
want_names=$(printf '%s\n' "$want" | sorted)
# The command certbot runs after a renewal, as its file has it.
have_reload() { sed -n 's/^renew_hook = //p' "$conf" 2>/dev/null | tail -1; }
# Less than a tenth of its life left: certbot's timer renews well before
# that (at a third), so this only happens when that did not work - on a
# host that was off, say. A share, not a number of days: certificates
# are valid for anything from six days to ninety.
runs_out() {
    from=$(date -d "$(openssl x509 -in "$live/cert.pem" -noout -startdate | cut -d= -f2)" +%s) || return 1
    till=$(date -d "$(openssl x509 -in "$live/cert.pem" -noout -enddate | cut -d= -f2)" +%s) || return 1
    now=$(date +%s)
    [ $(( (till - now) * 10 )) -lt $(( till - from )) ]
}

case $1 in
check)
    if [ ! -s "$live/cert.pem" ]; then
        echo "certificate: absent -> issued for $want_names"
        exit 0
    fi
    [ "$(have_names)" = "$want_names" ] || echo "names: $(have_names) -> $want_names"
    ! runs_out || echo "valid until: $(openssl x509 -in "$live/cert.pem" -noout -enddate | cut -d= -f2) -> renewed"
    [ "$(have_reload)" = "$reload" ] || echo "reload: ${reload:+(another) -> }${reload:-(a command) -> none}"
    ;;
apply)
    issue=no
    if [ ! -s "$live/cert.pem" ] || [ "$(have_names)" != "$want_names" ] || runs_out; then issue=yes; fi
    if [ "$issue" = yes ]; then
        set -- certonly --non-interactive --agree-tos --email "$email" --cert-name "$name" --renew-with-new-domains
        [ -z "$server" ] || set -- "$@" --server "$server"
        if [ "$method" = webroot ]; then
            mkdir -p "$webroot"
            set -- "$@" --webroot --webroot-path "$webroot"
        else
            set -- "$@" --standalone
        fi
        if [ -s "$live/cert.pem" ] && runs_out && [ "$(have_names)" = "$want_names" ]; then set -- "$@" --force-renewal; fi
        for d in $want; do set -- "$@" -d "$d"; done
        out=$(certbot "$@" 2>&1) || { printf '%s\n' "$out" | grep -v '^Saving debug log' | tail -8 >&2; exit 1; }
    fi
    # The command for renewals, kept where certbot looks for it.
    if [ "$(have_reload)" != "$reload" ]; then
        tmp=$(mktemp "$conf.XXXXXX")
        sed '/^renew_hook = /d' "$conf" > "$tmp"
        if [ -n "$reload" ]; then
            awk -v hook="renew_hook = $reload" '{ print } /^\[renewalparams\]/ { print hook }' "$tmp" > "$tmp.2" && mv -f "$tmp.2" "$tmp"
        fi
        chmod --reference="$conf" "$tmp"; mv -f "$tmp" "$conf"
    fi
    # A new certificate is of no use until what serves it has read it.
    if [ "$issue" = yes ] && [ -n "$reload" ]; then
        sh -c "$reload" >/dev/null 2>&1 || { echo "the certificate is there, but the reload command failed: $reload" >&2; exit 1; }
    fi
    ;;
*) echo "unknown operation: $1" >&2; exit 2 ;;
esac

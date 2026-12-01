# fleetreeve.acme

TLS certificates from [Let's Encrypt](https://letsencrypt.org) - or
another authority that speaks ACME - with certbot: obtained, renewed, and
whatever uses them told when there is a new one. For the Red Hat family
and for Debian and Ubuntu.

```yaml
# site.yaml
include:
  - module: fleetreeve.acme
```

```yaml
# data/groups/web.yaml
acme_email: ops@example.com
acme_certificates:
  - name: www
    domains: [www.example.com, example.com]
    method: webroot
    reload: systemctl reload nginx
```

The certificate and its key are then in `/etc/letsencrypt/live/www/`:
`fullchain.pem` and `privkey.pem` are what a web server wants.

| | |
| --- | --- |
| role `main` | certbot, its renewal timer, the directory for the webroot way, and the certificates in `acme_certificates` |
| type `fleetreeve.acme.certificate` | one certificate, titled by a name of your choosing |

## Variables

| | default | |
| --- | --- | --- |
| `acme_email` | required | where the authority sends notices about your certificates |
| `acme_certificates` | `[]` | the certificates; fields below |
| `acme_staging` | `false` | use Let's Encrypt's test authority. Its certificates are not trusted by browsers, and it does not count against the limits below: use it while trying things out |
| `acme_server` | Let's Encrypt | another ACME authority, by the address of its directory |
| `acme_webroot` | `/var/www/acme` | for the webroot way: the directory your web server serves the proofs from |

Each certificate, as an entry of `acme_certificates` or as parameters of
the type (which also takes `email` and `server` itself):

| | default | |
| --- | --- | --- |
| `name` | required | a name for it (the type's title): its directory under `/etc/letsencrypt/live` |
| `domains` | required | the names it is for |
| `method` | `standalone` | how the host proves the names are its own, see below |
| `webroot` | `acme_webroot` | with `webroot`: the directory |
| `reload` | | a command to run whenever the certificate is new |
| `ensure` | `present` | `absent` deletes the certificate and its key from the host |

## Proving a name is yours

The authority connects to each name on port 80 and asks for a file it
just handed out. So every name must point at this host, and port 80 must
be reachable from the internet, before a certificate can be had.

- **`standalone`**: certbot answers on port 80 itself for a moment. For
  hosts where nothing else listens there. With a web server on port 80
  it fails.
- **`webroot`**: your web server answers, from a directory certbot
  writes the file to. It has to serve
  `/.well-known/acme-challenge/` from that directory, over plain HTTP,
  for every name. In nginx, in the server block for port 80:

  ```nginx
  location /.well-known/acme-challenge/ { root /var/www/acme; }
  ```

Names that are not reachable from the internet, and wildcards
(`*.example.com`), need the proof to go through DNS, which this module
does not do.

## Things to know

- **Taking it off a host again.** A `fleetreeve.acme.certificate` that
  leaves the configuration is deleted from the host, with its key;
  certbot's account with the authority stays. Taking the module itself
  off a host removes certbot where fleetreeve installed it. It takes
  fleetreeve 0.5.0.
- **Renewing is certbot's own job.** Its timer looks twice a day and
  renews a certificate well before it runs out. This module makes sure
  that timer runs, and steps in itself only when a certificate has less
  than a tenth of its life left all the same - on a host that was off
  for weeks, say.
- **Set `reload`** for anything that keeps the certificate in memory,
  which is every web server. It runs when the certificate is first
  obtained, when its names change, and at every renewal.
- A change in `domains` gets a new certificate for exactly those names,
  under the same name and in the same place.
- **Let's Encrypt limits how many certificates you may ask for** per
  week and per set of names. A mistake repeated at every run can use
  that up for days. Try a new set-up with `acme_staging: true` first.
- A web server that needs the certificate to start cannot serve the
  proof for its own first certificate. Start it without TLS, get the
  certificate, then switch TLS on - two runs, or two steps with
  `require`.
- The private key never leaves the host and is readable by root only.
  A program that does not start as root needs the key handed to it some
  other way.
- Taking a certificate out of `acme_certificates` leaves it on the host,
  and certbot goes on renewing it. Use `ensure: absent`.

Tested by applying it in containers of CentOS Stream 9 and Debian 12
against Pebble, Let's Encrypt's own test server: obtaining certificates
both ways, adding a name, changing only the reload command, a renewal by
certbot itself with the command run, and deletion. Pebble was set to
accept every proof, so the proofs themselves - port 80, your web server,
DNS - were not exercised. Not run against Let's Encrypt.

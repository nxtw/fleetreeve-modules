# fleetreeve.mail

Outgoing mail for a host: everything it sends goes to your mail relay,
and root's mail to you. With Postfix, set up to send only. For the Red
Hat family and for Debian and Ubuntu.

This is for hosts that need to *send* mail - reports of cron jobs, of
automatic updates, of a failed disk. It is not a mail server.

```yaml
# site.yaml
include:
  - module: fleetreeve.mail
```

```yaml
# data/common.yaml
mail_relay: smtp.example.com
mail_relay_user: hosts@example.com
mail_relay_password: "..."          # encrypted in your data
mail_domain: example.com
mail_root_to: ops@example.com
```

| | |
| --- | --- |
| role `main` | Postfix, listening on the host itself only, keeping no mail, and passing everything to the relay |

## Variables

| | default | |
| --- | --- | --- |
| `mail_relay` | required | your mail server or provider |
| `mail_relay_port` | `587` | |
| `mail_relay_tls` | `verify` | how the connection to the relay is protected; see below |
| `mail_relay_user` | | a login at the relay, if it wants one |
| `mail_relay_password` | | its password. Kept on the host in a file only root can read, and never shown |
| `mail_domain` | the host's own | the domain mail is sent from: `root` becomes `root@<this>` |
| `mail_root_to` | | where mail for root goes |
| `mail_aliases` | `{}` | other local names and where their mail goes, as `name: address` |

## The connection to the relay

| `mail_relay_tls` | |
| --- | --- |
| `verify` | Only over TLS, and only to a relay that shows a certificate for the name in `mail_relay`, issued by an authority the host trusts. Nobody can read the mail on the way, and nobody can answer in the relay's place. The default, and what a provider's relay needs |
| `encrypt` | Only over TLS, with whatever certificate the relay shows. Keeps out someone who only listens, not someone who can answer in the relay's place - who would then get the mail, and the login. For a relay of your own with a certificate nobody else signed |
| `may` | TLS when the relay offers it, otherwise in the clear |
| `none` | Never TLS. Refused together with a login |

A login is only ever sent over an encrypted connection: where there is
none, the mail waits in the queue instead. With `verify`, give
`mail_relay` as the name the relay's certificate is for, not as an
address.

## Things to know

- **Taking it off a host again.** Take the module out of a host's
  configuration (or the host out of the group that gets it) and the next
  run removes what the module put there: services it set going are
  stopped, and the files, packages and accounts that fleetreeve created
  go. What was on the host before fleetreeve managed it is left. It
  takes fleetreeve 0.5.0.
- **Set `mail_root_to`.** Nearly everything a host has to say it says to
  root; without this it is sent to `root@` your domain, which may be
  nobody.
- Postfix listens on the host itself only: nothing outside can hand it
  mail, and it is not a relay for others.
- Many relays only accept mail from a sender they know. `mail_domain`
  should then be a domain the relay lets this login send for.
- Names are rewritten as the mail leaves, not through `/etc/aliases`:
  nothing is delivered on the host, so that file is never looked at.
- Other settings in Postfix's `main.cf` are left as they are; only the
  ones this needs are set.
- To try it: `echo test | mail -s test root` (or `sendmail root`), then
  `postqueue -p` for what is waiting and `journalctl -u postfix` for why.

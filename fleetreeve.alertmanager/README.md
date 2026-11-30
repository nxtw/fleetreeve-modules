# fleetreeve.alertmanager

Alertmanager, from the project's own release: it takes the alerts
Prometheus raises, groups them, keeps quiet about what you silenced, and
sends the rest where you say - mail, a chat, a pager, a webhook.

```yaml
# site.yaml
include:
  - module: fleetreeve.prometheus
    when: host.groups has "monitoring"
  - module: fleetreeve.alertmanager
    when: host.groups has "monitoring"
```

```yaml
# data/common.yaml
alertmanager_prometheus: prometheus     # Prometheus finds it, by export
```

Prometheus ([`fleetreeve.prometheus`](../fleetreeve.prometheus)) brings
the rules that decide what an alert is - a host that does not answer, a
disk nearly full, and so on - and sends them here.

Needs fleetreeve 0.1.6 or newer. The binary is fetched from the
project's release and checked against the checksum in this module before
it is installed; it runs as its own user.

## Where alerts go

**Out of the box: nowhere.** Alerts are to be seen in Alertmanager (and
in Prometheus and Grafana) and nobody is told, until you say who.

### By mail

```yaml
alertmanager_email_to: [you@example.com]
alertmanager_smtp_user: alerts.sender@gmail.com     # the account that sends
```

That is all for **Gmail**, which is the server unless you name another.
What Gmail asks of the account:

1. 2-Step Verification is on (Google account, Security).
2. An **app password** for it: <https://myaccount.google.com/apppasswords>.
   Sixteen letters; the account's own password does not work.

The password does not have to pass through fleetreeve. Put it on the
host, in the file Alertmanager reads it from:

```sh
sudo install -m 0640 -o root -g alertmanager /dev/null /etc/alertmanager/smtp-password
sudoedit /etc/alertmanager/smtp-password          # the app password, on one line
```

Or give it as `alertmanager_smtp_password`, from wherever you keep
secrets, and the module writes that file. Either way the password is not
in Alertmanager's configuration, and only root and Alertmanager read it.
(Moving from the variable to a file by hand: the run after you drop the
variable removes the file once, as it does with anything that leaves the
manifest. Put it back after.)

Mail is sent from the account's address, to everyone in
`alertmanager_email_to`, when an alert starts and again when it is over.
Gmail lets an account send some 500 mails a day; the grouping in
`alertmanager_route` keeps alerts far below that.

Another mail server is a matter of settings:

| Variable | Default | |
| --- | --- | --- |
| `alertmanager_email_to` | `[]` | who gets the alerts; empty: no mail |
| `alertmanager_smtp_host` | `smtp.gmail.com:587` | the mail server and its port |
| `alertmanager_smtp_user` | | the account that sends |
| `alertmanager_smtp_from` | the account | the sender on the mail |
| `alertmanager_smtp_password` | | the password; empty: the file is yours |
| `alertmanager_smtp_password_file` | `/etc/alertmanager/smtp-password` | where it is read from |
| `alertmanager_smtp_require_tls` | `true` | refuse a connection that is not encrypted |
| `alertmanager_email_resolved` | `true` | also mail when an alert is over |

A relay on your own network that asks for no login: its address in
`alertmanager_smtp_host`, a sender in `alertmanager_smtp_from`, and
`alertmanager_smtp_require_tls: false` if it offers no encryption.

### Anything else

Chat, a pager, a webhook: receivers, written as [Alertmanager's own
configuration](https://prometheus.io/docs/alerting/latest/configuration/)
has them. The mail above is added to the receiver the route names.

```yaml
alertmanager_receivers:
  - name: default
    webhook_configs:
      - url: "https://hooks.example.com/alerts"
```

The configuration is `/etc/alertmanager/alertmanager.yml`, readable by
root and Alertmanager only, since receivers hold addresses that are
secrets. `amtool` checks it before it replaces the one in use: a
configuration Alertmanager would refuse fails the run and changes
nothing. A change is read without a restart.

To see that it arrives, raise an alert by hand on the host:

```sh
amtool --alertmanager.url=http://127.0.0.1:9093 alert add Test severity=warning instance=test
```

It is mailed within a minute, and once more when it ends five minutes later.

## Settings

| Variable | Default | |
| --- | --- | --- |
| `alertmanager_listen` | `127.0.0.1:9093` | address and port of its interface |
| `alertmanager_external_url` | | the address people reach it by: where the links in notifications point |
| `alertmanager_prometheus` | | a tag (`prometheus`): offer it to the Prometheus that collects it |
| `alertmanager_grafana` | | a tag (`grafana`): offer it to Grafana as a data source |
| `alertmanager_email_to`, `alertmanager_smtp_*` | | mail, see above |
| `alertmanager_receivers` | one, empty | where else alerts go |
| `alertmanager_route` | everything to `default`, grouped by alert and host, repeated every 4 hours | which alerts go where, how often |
| `alertmanager_inhibit_rules` | a critical alert quiets the warnings of the same host | |
| `alertmanager_global` | `{}` | settings for all receivers |
| `alertmanager_manage_config` | `true` | `false`: the configuration is a file of your own |
| `alertmanager_version`, `alertmanager_checksums` | 0.35.1 | another version needs its checksums |
| `alertmanager_flags` | `[]` | further flags |
| `alertmanager_url` | GitHub | a mirror of the releases |

## Reaching its interface

Like Prometheus's, Alertmanager's interface has **no login**, and it does
more than show: whoever reaches the port can silence every alert. So it
listens on the host itself only. From your own machine:

```sh
ssh -L 9093:127.0.0.1:9093 <host>          # then: http://localhost:9093
```

A Prometheus on another host needs it on the network
(`alertmanager_listen: ":9093"`); then let only that host through the
firewall. The export follows: an Alertmanager on localhost is offered as
`127.0.0.1`, one on the network by its host's address.

## Things to know

- **Taking it off a host again.** Take the module out of the host's
  configuration (or the host out of the group that gets it) and the next
  run stops the service and removes the program, the unit, the
  configuration and the user. It takes fleetreeve 0.4.0. The data
  directory is kept when there is something in it; remove it yourself
  when the data may go.
- **Message templates of your own** are files you put in
  `/etc/alertmanager/templates/*.tmpl` (with `source:`, they are full of
  `{{ }}`). Text with `{{ }}` cannot be in a variable, so a receiver that
  needs it inline needs `alertmanager_manage_config: false` and the
  configuration as a file of your own, declared with `source:` and
  `notify: service[alertmanager]`.
- **One Alertmanager, not a cluster.** It does not listen for peers.
- **Silences** and what was already sent are in `/var/lib/alertmanager`.
- **Removing** the module from a host leaves Alertmanager installed and
  running; stop and remove it yourself.

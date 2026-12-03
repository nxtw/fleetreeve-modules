# Changelog

What changed in each tagged version of this repository, per module.

## v0.20.0

Needs fleetreeve 0.9.0 or later, which brings connections between
modules.

- **The monitoring modules find each other by themselves.** Give a host
  `fleetreeve.node_exporter` and the hosts with `fleetreeve.prometheus`
  read it; Prometheus, Loki and Alertmanager are Grafana's data sources;
  Prometheus knows its Alertmanager. Nothing to set on either side, and
  it shows in the console under *Connections*, where it can be turned
  off for all hosts or for one (`connections_off` in the inventory).
- **Gone, because nothing is left to set:** `node_exporter_export`,
  `prometheus_grafana`, `alertmanager_prometheus`,
  `alertmanager_grafana` and `loki_grafana`. A project that still sets
  them loses nothing: they are ignored, and the connection is there
  anyway. **What changes:** a project that left one of them empty to
  *not* have the connection now has it; turn it off as above.
- `prometheus_tag` and `grafana_tag` stay, for what your own manifests
  export for a Prometheus server or a Grafana.
- `fleetreeve.node_exporter` 0.3.0, `fleetreeve.prometheus` 0.4.0,
  `fleetreeve.alertmanager` 0.3.0, `fleetreeve.loki` 0.2.0,
  `fleetreeve.grafana` 0.2.0.

## v0.19.0

Needs fleetreeve 0.5.0 or later, which refuses a module that does not say
how its work is undone. Every module here now does, and every module's
version went up by one.

- **All modules: off a host again, cleanly.** Take a module out of a
  host's configuration, or the host out of the group that gets it, and
  the next run removes what the module put there. Each README says under
  "Things to know" what goes and what stays.
- **Types that are removed when they leave the configuration**, on a
  host where fleetreeve made them: `fleetreeve.firewalld.port` and
  `fleetreeve.ufw.port` (closed again), `fleetreeve.selinux.port` and
  `.fcontext`, `fleetreeve.postgresql.setting` (back to the default) and
  `.access`, `fleetreeve.acme.certificate` (the certificate and its key),
  `fleetreeve.gitlab_runner.runner` (unregistered),
  `fleetreeve.docker.project` (containers and networks),
  `fleetreeve.accounts.authorized_keys`.
- **Types that stay, because they are data:**
  `fleetreeve.postgresql.database` and `.role`. With `remove: all` on
  the resource they are dropped. The volumes of a
  `fleetreeve.docker.project` stay too; `remove: all` takes those that
  Compose made for the project.
- **Stays as last set:** `fleetreeve.selinux.boolean`, the SELinux mode,
  the host name and the time zone. What they were before is not known.
- New parameters: `ensure` on `fleetreeve.accounts.authorized_keys`
  (absent removes the account's `authorized_keys`) and on
  `fleetreeve.postgresql.access` (absent takes the block out of
  `pg_hba.conf`); `volumes` on `fleetreeve.docker.project` (with
  `ensure: absent`, also remove the project's volumes).
- `fleetreeve.gitlab_runner.runner`: `ensure: absent` no longer asks for
  the tokens, and does not need gitlab-runner installed when the runner
  is not registered.
- `fleetreeve.docker`: an account that fleetreeve put in the `docker`
  group is taken out of it again. `fleetreeve.homeassistant`: the image
  and the firewall port go with the container. `fleetreeve.ufw`: ufw is
  disabled again on a host where fleetreeve enabled it.

## v0.18.0

Needs fleetreeve 0.4.0 or later: these modules use `undo`, which earlier
versions do not know.

- `fleetreeve.prometheus` 0.3.1, `fleetreeve.alertmanager` 0.2.1,
  `fleetreeve.loki` 0.1.1, `fleetreeve.node_exporter` 0.2.1: **a host the
  module is taken from is left clean.** The programs the module
  installed under `/usr/local/bin` are removed; with fleetreeve 0.4.0 the
  service is stopped first, and its unit, configuration and user go as
  well. What the service collected stays: the data directory is kept
  when there is something in it, and is yours to remove.

## v0.17.0

- New: **`fleetreeve.loki`** - Loki from the project's release, verified
  by checksum: the logs of your hosts in one place. One Loki on one
  host, its logs in files there, kept for 31 days unless you say
  otherwise. It listens on the host itself only, since it has no login;
  its configuration is checked by Loki before it is used. It offers
  itself to Grafana as a data source by export (`loki_grafana`). It
  keeps logs and does not collect them: an agent on each host has to
  send them.

## v0.16.1

- `fleetreeve.firewalld` 0.2.1: a port with `source` that was also open
  to everyone is closed for everyone, so that the addresses named are
  really the only ones let in. In 0.2.0 it stayed open.

## v0.16.0

- `fleetreeve.firewalld` 0.2.0: **a port for some addresses only.**
  `fleetreeve.firewalld.port` takes `source` - an address or network, or
  several - and then lets in those and nobody else. The addresses named
  are kept to: one that is taken off the list, or changed, is shut out
  again. With `optional: true` the resource does nothing on a host where
  firewalld is not running, for a rule that should hold wherever
  firewalld is in use. A port without `source` works as before.
- `fleetreeve.node_exporter`, `fleetreeve.prometheus`: the READMEs show
  how to let only the Prometheus server reach a host's measurements.

## v0.15.0

- `fleetreeve.alertmanager` 0.2.0: **alerts by mail are a matter of
  settings.** `alertmanager_email_to` and `alertmanager_smtp_user` are
  all it takes with Gmail, whose server is the default; server, sender,
  encryption and whether the end of an alert is mailed can all be set.
  The account's password is in a file of its own that only root and
  Alertmanager read - written from `alertmanager_smtp_password`, or put
  there by hand so that fleetreeve never sees it. Existing
  configurations are not changed by this.

## v0.14.0

- New: **`fleetreeve.alertmanager`** - Alertmanager from the project's
  release, verified by checksum. Its interface is on the host itself
  only; its configuration, which may hold passwords, is readable by root
  and Alertmanager and checked by `amtool` before it is used. It offers
  itself to Prometheus and to Grafana by export. Out of the box it sends
  alerts nowhere: say where in `alertmanager_receivers`.
- `fleetreeve.prometheus` 0.3.0: **alerts.** It sends them to the
  Alertmanagers that exported themselves, and comes with rules for the
  basics of hosts (`prometheus_host_rules`): a target down, disk, file
  entries, memory, load, clock, a restart. Rules of your own are files in
  `/etc/prometheus/rules.d`. *If you have 0.2.0:* the rules are worked
  out from the next run on and show in Prometheus; nothing is sent
  anywhere until there is an Alertmanager.

## v0.13.0

- New: **`fleetreeve.grafana`** - Grafana from Grafana's own repository.
  It listens on the host itself until told otherwise, its administrator
  never has the password `admin` (one is made up on the host, or yours is
  set), nobody can register, and nothing is reported to Grafana Labs.
  Data sources and dashboards are files: yours, exported ones, and a
  dashboard "Hosts" for what node_exporter measures.
- `fleetreeve.prometheus` 0.2.0: `prometheus_grafana` offers the server
  to Grafana as a data source, by export.

## v0.12.1

- `fleetreeve.prometheus` 0.1.1: **its interface now listens on the server
  itself only** (`prometheus_listen: "127.0.0.1:9090"`). The interface
  has no login, and 0.1.0's default, `:9090`, offered every measurement
  to whoever could reach the host. *If you applied 0.1.0:* update, and
  the server goes back to listening locally at the next run; set
  `prometheus_listen: ":9090"` yourself, with a firewall rule, if open
  is what you want.

## v0.12.0

- New module `fleetreeve.prometheus` 0.1.0: the Prometheus server from the
  project's release, verified by checksum, with its configuration
  checked by `promtool` - and its targets collected from what hosts
  export, so that no list of hosts is kept by hand. With the type
  `fleetreeve.prometheus.target` for targets of your own. Needs fleetreeve
  0.1.6.
- `fleetreeve.node_exporter` 0.2.0: `node_exporter_export: prometheus`
  offers each host as a target to the Prometheus server. Off by default;
  nothing changes for hosts that do not set it.

## v0.11.1

- `fleetreeve.postgresql` 0.1.1: **`pg_hba.conf` is now edited as the
  `postgres` user, not as root.** The file's directory belongs to that
  user, and 0.1.0 made a copy with a fixed name there as root: whoever
  controls the `postgres` account could have had root overwrite another
  file through a symbolic link. Nothing to do but update.
- `fleetreeve.backup` 0.1.1: the backup script runs with a umask of 077,
  so that a file a `backup_before` command creates - the documented
  database dump - is readable by root only. With 0.1.0 such a file was
  readable by every user of the host. *If you applied 0.1.0 with a
  command that writes a dump:* `chmod 600` the file once; an existing
  file keeps the permissions it has.

## v0.11.0

Three larger modules:

- `fleetreeve.postgresql` 0.1.0: the server as the distribution packages
  it; settings through `ALTER SYSTEM`, with a restart only when one
  needs it; access rules as a block in `pg_hba.conf` that is taken back
  if PostgreSQL refuses a line; and the types `fleetreeve.postgresql.role`,
  `.database`, `.setting` and `.access`.
- `fleetreeve.backup` 0.1.0: restic to storage of your choosing, on a
  timer, with a policy for what is kept, commands before and after, and
  a metric for monitoring.
- `fleetreeve.acme` 0.1.0: certificates from Let's Encrypt with certbot -
  the type `fleetreeve.acme.certificate`, by the standalone or the
  webroot way, with a command to run whenever a certificate is new.

- `fleetreeve.fail2ban` 0.1.1: on the Red Hat family it no longer
  declares the package `epel-release`, which kept it from being used
  together with another module that needs EPEL.

## v0.10.1

- `fleetreeve.mail` 0.2.0: **the relay now has to prove who it is.** The
  default for `mail_relay_tls` is the new `verify`: only over TLS, to a
  relay with a certificate for its name from an authority the host
  trusts. With 0.1.0's default, `encrypt`, any certificate was accepted,
  so someone able to answer in the relay's place could have received the
  mail and the relay's login. A login is now never sent over a connection
  that is not encrypted, and `none` together with a login is refused.
  *If you applied 0.1.0:* nothing to do for a relay with a proper
  certificate; for one with a certificate of your own making, set
  `mail_relay_tls: encrypt` knowingly.

## v0.10.0

Five more modules:

- `fleetreeve.journald` 0.1.0: the journal on disk, with a limit on the
  space and the age of what it keeps.
- `fleetreeve.logrotate` 0.1.0: logrotate and its timer, and the type
  `fleetreeve.logrotate.rule`; a rule with a mistake in it is refused.
- `fleetreeve.fail2ban` 0.1.0: fail2ban with the sshd jail, reading the
  journal; bans through firewalld on the Red Hat family and nftables on
  Debian and Ubuntu.
- `fleetreeve.mail` 0.1.0: Postfix that only sends - everything to your
  relay, with a login if it wants one, and root's mail to an address of
  yours.
- `fleetreeve.node_exporter` 0.1.0: node_exporter from the project's
  release, checked against a checksum before it is unpacked, as a
  service under a user of its own.

## v0.9.0

Six modules for what nearly every host needs:

- `fleetreeve.chrony` 0.1.0: time synchronisation - pools, servers, and
  networks to serve time to; chronyd checks its configuration before it
  goes live.
- `fleetreeve.updates` 0.1.0: automatic updates with `dnf-automatic` or
  `unattended-upgrades` - all updates or security fixes only, with or
  without reboots.
- `fleetreeve.ufw` 0.1.0: the firewall on Debian and Ubuntu, with the
  type `fleetreeve.ufw.port`. Ports are allowed before the firewall is
  switched on.
- `fleetreeve.sysctl` 0.1.0: kernel settings from data, and the type
  `fleetreeve.sysctl.setting` for one setting next to what needs it.
- `fleetreeve.timezone` 0.1.0 and `fleetreeve.hostname` 0.1.0.

## v0.8.0

- New module `fleetreeve.homeassistant` 0.1.0: Home Assistant as its
  official container - the version you name, on the host's network or a
  bridge, with the devices you hand it - and, if you set them,
  `configuration.yaml` and `secrets.yaml` from data, with a restart when
  one of them changes. What Home Assistant configures itself is left to
  it. Needs `fleetreeve.docker`.
- `fleetreeve.docker` 0.3.0: `ensure: absent` on a Compose project now
  leaves the project's directory, and anything else in it, where it is;
  only the containers, networks, `compose.yaml` and `.env` go. Before, an
  empty directory was removed and one with files in it made the run
  fail.

## v0.7.0

- **This version needs fleetreeve 0.1.4 or newer.** The conditions in
  every module are now written the way fleetreeve 0.1.4 lets them be
  read - `when: docker_repo and facts.os.family == "redhat"` instead of
  `when: and .docker_repo (eq .facts.os.family "redhat")` - which older
  versions cannot read. Nothing else changed: the modules compile to the
  same resources as before. Stay on v0.6.0 with an older fleetreeve.
  Versions: `fleetreeve.accounts` 0.2.2, `fleetreeve.docker` 0.2.1, `fleetreeve.gitlab_runner` 0.1.1, `fleetreeve.nginx` 0.2.1, `fleetreeve.selinux` 0.1.1.

## v0.6.0

- `fleetreeve.docker` 0.2.0: new type `fleetreeve.docker.compose`, a
  Docker Compose project from a compose file in your configuration. The
  file is checked by Compose before it replaces the old one, and the
  project is kept as the file says: services added, changed, removed or
  stopped are put right, the others are left alone. Projects can also be
  listed in data (`docker_compose`). The part that keeps a project up is
  a type of its own, `fleetreeve.docker.project`. Nothing changes for
  hosts that use the module without projects.

## v0.5.0

- New module `fleetreeve.docker` 0.1.0: Docker Engine from Docker's own
  package repository on the Red Hat and Debian families, verified with
  the signing key the module carries; `daemon.json` from data, with log
  rotation as a baseline and checked by `dockerd --validate` before it
  replaces the old one; the service; and the accounts that may use Docker
  without sudo.

## v0.4.1

- `fleetreeve.accounts` 0.2.1: the process that writes an account's keys
  as that account is now started with an empty environment and in a
  session of its own. In 0.2.0 it inherited the environment of the
  fleetreeve agent, which the account could read while the process ran -
  including a token, where the agent was started with one in its
  environment - and, when fleetreeve was run from a shell, root's
  terminal. Nothing to do but update; skip 0.2.0.

## v0.4.0

- `fleetreeve.accounts` 0.2.0: **the SSH keys of an account are now
  written by a process running as that account, not by root.** An account
  owns its home directory and could, with a symbolic link placed at the
  right moment, make root write the keys somewhere else - into root's own
  `authorized_keys`, for instance. That needed an account on the host, no
  sudo, and winning a race; it is closed. New type
  `fleetreeve.accounts.authorized_keys`, which the `user` type uses.

  *What you have to do, if you applied 0.1.0 to hosts:* in 0.1.0 `.ssh`
  and `authorized_keys` were `file` resources. Once they are no longer in
  the manifest, fleetreeve removes the ones it created - after the new
  type has written the keys, so the accounts would be without keys until
  the run after. Avoid that by telling fleetreeve to stop tracking the old
  resources before the first run with the new module, for each account:

  ```sh
  fleetreeve state rm site.yaml 'file[/home/alice/.ssh/authorized_keys]' 'file[/home/alice/.ssh]'
  ```

  or by making that first run with `-no-prune` (for hosts that pull:
  `-no-prune` on the server for one interval). `fleetreeve state site.yaml`
  shows what is tracked. Nothing changes in your data. If you never
  applied 0.1.0, there is nothing to do.

  If you have 0.1.0 on hosts with accounts that have no sudo, update soon.

## v0.3.0

Three new modules.

- `fleetreeve.sshd` 0.1.0: the OpenSSH server, with its settings in a
  drop-in that sshd checks before it goes live, and the
  `fleetreeve.sshd.config` type for further drop-ins such as `Match`
  blocks.
- `fleetreeve.accounts` 0.1.0: people's accounts from data, with their
  SSH keys, groups and sudo rights; the `fleetreeve.accounts.user` type.
- `fleetreeve.selinux` 0.1.0: the types `fleetreeve.selinux.boolean`,
  `fleetreeve.selinux.port` and `fleetreeve.selinux.fcontext`, and a role
  that declares them from data.

## v0.2.0

- `fleetreeve.nginx` 0.2.0: **a site's web root is now owned by root**
  instead of by the nginx user, so that a compromised nginx process cannot
  rewrite the content it serves. nginx still reads it (mode 0755).

  *What you have to do:* on the first run after updating, the owner of
  every existing web root changes to root; files inside are left as they
  are. If something writes into a web root as the nginx user, it will no
  longer be able to create files there: declare that directory yourself
  with the owner it needs.

## v0.1.0

The first version: the three modules that until now only shipped as
examples with fleetreeve.

- `fleetreeve.nginx` 0.1.0: nginx, and the `fleetreeve.nginx.vhost` type.
- `fleetreeve.firewalld` 0.1.0: firewalld, and the
  `fleetreeve.firewalld.port` type.
- `fleetreeve.gitlab_runner` 0.1.0: GitLab Runner, with runners written
  from data or registered by the host through the
  `fleetreeve.gitlab_runner.runner` type.

# fleetreeve modules

Modules for [fleetreeve](https://github.com/nxtw/fleetreeve), maintained
alongside it. A module bundles roles and resource types around one
subject, so that a project can manage it without writing the manifests
itself.

| Module | What it manages | Roles | Types |
| --- | --- | --- | --- |
| [`fleetreeve.nginx`](fleetreeve.nginx) | nginx, and virtual hosts as resources of their own | `main` | `fleetreeve.nginx.vhost` |
| [`fleetreeve.firewalld`](fleetreeve.firewalld) | firewalld, and open ports as resources of their own | `main` | `fleetreeve.firewalld.port` |
| [`fleetreeve.ufw`](fleetreeve.ufw) | the firewall on Debian and Ubuntu, and open ports as resources of their own | `main` | `fleetreeve.ufw.port` |
| [`fleetreeve.chrony`](fleetreeve.chrony) | time synchronisation: where a host gets its time from | `main` | |
| [`fleetreeve.updates`](fleetreeve.updates) | automatic package updates, and whether a host may reboot for them | `main` | |
| [`fleetreeve.timezone`](fleetreeve.timezone) | the time zone | `main` | |
| [`fleetreeve.hostname`](fleetreeve.hostname) | the host name, by default the one in the inventory | `main` | |
| [`fleetreeve.sysctl`](fleetreeve.sysctl) | kernel settings, kept across reboots and applied at once | `main` | `fleetreeve.sysctl.setting` |
| [`fleetreeve.journald`](fleetreeve.journald) | the systemd journal: kept across reboots, and kept from filling the disk | `main` | |
| [`fleetreeve.logrotate`](fleetreeve.logrotate) | log rotation, and rules for your own log files as resources | `main` | `fleetreeve.logrotate.rule` |
| [`fleetreeve.fail2ban`](fleetreeve.fail2ban) | fail2ban: addresses that keep failing to log in are shut out for a while | `main` | |
| [`fleetreeve.mail`](fleetreeve.mail) | outgoing mail: everything a host sends goes to your relay, and root's mail to you | `main` | |
| [`fleetreeve.node_exporter`](fleetreeve.node_exporter) | Prometheus node_exporter, from the project's release, verified; can offer each host as a target | `main` | |
| [`fleetreeve.prometheus`](fleetreeve.prometheus) | Prometheus itself, with its targets collected from what hosts export | `main` | `fleetreeve.prometheus.target` |
| [`fleetreeve.grafana`](fleetreeve.grafana) | Grafana, with a password of its own, data sources and dashboards as files | `main` | |
| [`fleetreeve.alertmanager`](fleetreeve.alertmanager) | Alertmanager: takes Prometheus's alerts and sends them where you say | `main` | |
| [`fleetreeve.loki`](fleetreeve.loki) | Loki: the logs of your hosts in one place, to read in Grafana | `main` | |
| [`fleetreeve.sshd`](fleetreeve.sshd) | the OpenSSH server, hardened with a drop-in that is checked before it goes live | `main` | `fleetreeve.sshd.config` |
| [`fleetreeve.accounts`](fleetreeve.accounts) | people's accounts, with their SSH keys and sudo rights, from data | `main` | `fleetreeve.accounts.user`, `.authorized_keys` |
| [`fleetreeve.selinux`](fleetreeve.selinux) | SELinux booleans, port labels and file contexts as resources of their own | `main` | `fleetreeve.selinux.boolean`, `.port`, `.fcontext` |
| [`fleetreeve.acme`](fleetreeve.acme) | TLS certificates from Let's Encrypt: obtained, renewed, and whatever uses them told | `main` | `fleetreeve.acme.certificate` |
| [`fleetreeve.postgresql`](fleetreeve.postgresql) | PostgreSQL: the server, its settings, who may connect, and roles and databases as resources | `main` | `fleetreeve.postgresql.setting`, `.role`, `.database`, `.access` |
| [`fleetreeve.backup`](fleetreeve.backup) | backups with restic: encrypted, every night, with old ones thinned out | `main` | |
| [`fleetreeve.docker`](fleetreeve.docker) | Docker Engine from Docker's own repository, with `daemon.json` from data and checked before it goes live, and Compose projects as resources | `main` | `fleetreeve.docker.compose`, `.project` |
| [`fleetreeve.homeassistant`](fleetreeve.homeassistant) | Home Assistant as a container, with its version, devices, `configuration.yaml` and secrets from data (needs `fleetreeve.docker`) | `main` | |
| [`fleetreeve.gitlab_runner`](fleetreeve.gitlab_runner) | GitLab Runner from GitLab's own repository, with its runners configured from data (Red Hat family) | `main` | `fleetreeve.gitlab_runner.runner` |

The modules need fleetreeve 0.9.0 or newer. With 0.5.0 to 0.8.0 use
`v0.19.0` of this repository, with 0.1.4 or 0.1.5 `v0.11.1`, and with
anything older `v0.6.0`.

Each module's own README says what its roles do, which variables they
read and which parameters its types take.

## Using a module

In your project directory (the one with your `site.yaml`), add the module
you want, at a released version:

```sh
fleetreeve module add https://github.com/nxtw/fleetreeve-modules.git -path fleetreeve.nginx -version v0.15.0
```

`-path` names the module inside this repository; `-version` is one of its
[tags](https://github.com/nxtw/fleetreeve-modules/tags). The module is
copied into `modules/` in your project, and its source, version, exact
commit and a checksum are recorded in `modules.yaml` and `modules.lock`.
Commit all of that with your project.

Then use it:

```yaml
# site.yaml
include:
  - module: fleetreeve.nginx

resources:
  - fleetreeve.nginx.vhost: www
    server_name: www.example.com
    root: /usr/share/nginx/html/www
```

```sh
fleetreeve module list                    # what is installed, with its roles and types
fleetreeve types fleetreeve.nginx.vhost   # one type and its parameters
fleetreeve plan site.yaml                 # what it would change
```

A module's roles and scripts run as root on your hosts. Read what you add,
as you would any code.

## Updating

Run `fleetreeve module add` again with the new version. It replaces the
module and its lock entry, and `git diff` in your project then shows
exactly what changed. [CHANGELOG.md](CHANGELOG.md) says what each version
changed and whether you have to change anything.

## Versions

The repository is tagged as a whole: `v0.15.0` is one state of all modules.
Each module also carries its own `version:` in `module.yaml`, which only
goes up when that module changes. Versions follow semantic versioning: a
new major version when a project has to change something to keep working,
a minor one for additions, a patch for fixes.

The modules need fleetreeve 0.1.0 or later.

## Checking the modules

```sh
tests/run.sh
```

With `fleetreeve` on your `PATH` (or `FLEETREEVE=/path/to/fleetreeve`),
this loads every module, checks the syntax of every script, compiles
[a manifest](tests/site.yaml) that uses every role and type against the
facts of a CentOS Stream 9 and a Debian 12 host, and installs each module
into an empty project the way a user would. CI runs the same script with
the latest fleetreeve release on every push and pull request.

It checks that modules are well-formed, not what they do on a host. Before
a release the modules are also applied for real, on a machine or in a
container that can be thrown away; do the same with a change of yours.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Writing modules is covered in
fleetreeve's
[Developing modules](https://github.com/nxtw/fleetreeve/blob/main/docs/module-development.md)
guide. Modules under another namespace than `fleetreeve.` are best kept in
a repository of your own: `fleetreeve module add` takes any git URL.

Security problems are reported privately; see [SECURITY.md](SECURITY.md).

## Licence

[Apache-2.0](LICENSE).

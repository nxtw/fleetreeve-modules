# fleetreeve.prometheus

[Prometheus](https://prometheus.io): the server that collects and keeps
measurements. Installed from the project's own release, verified by
checksum, run as a user of its own - and **told what to scrape by the
hosts themselves**: each host exports itself as a target, and the
Prometheus server collects them. Add a host, and it is monitored; remove
one, and it is gone from the list. For any Linux with systemd, on amd64
or arm64.

**It needs fleetreeve 0.1.6 or newer**, for
[exported resources](https://github.com/nxtw/fleetreeve/blob/main/docs/exported-resources.md).

```yaml
# site.yaml
include:
  - module: fleetreeve.node_exporter           # on every host: its measurements ...
  - module: fleetreeve.prometheus              # ... and on one, the server
    when: host.groups has "monitoring"
```

That is all: a host with node_exporter is a target of the Prometheus
server, with nothing to set. After the hosts have run once and the Prometheus server
after them, `http://127.0.0.1:9090/targets` on the server lists every
host. The interface listens on the server itself only, until you decide
otherwise; see [Reaching its interface](#reaching-its-interface).

| | |
| --- | --- |
| role `main` | the user `prometheus`, the binaries in `/usr/local/bin`, `/etc/prometheus/prometheus.yml`, the targets hosts exported, the service running and enabled |
| type `fleetreeve.prometheus.target` | something to scrape, titled by a name of your choosing: for a host to export |

## Variables

| | default | |
| --- | --- | --- |
| `prometheus_version` | `3.16.0` | the release to install |
| `prometheus_checksums` | those of 3.16.0 | the SHA-256 of that release's archives, per architecture |
| `prometheus_listen` | `127.0.0.1:9090` | address and port of its interface: by default the server itself only |
| `prometheus_retention` | `15d` | how long measurements are kept |
| `prometheus_scrape_interval` | `30s` | how often targets are asked |
| `prometheus_tag` | `prometheus` | the tag of what your own manifests export for this server, see below |
| `prometheus_targets_dir` | `/etc/prometheus/targets.d` | where they land. Exporting hosts must name the same directory |
| `prometheus_host_rules` | `true` | the alert rules below |
| `prometheus_evaluation_interval` | `30s` | how often alert rules are worked out |
| `prometheus_scrape_configs` | `[]` | further scrape configurations, written as Prometheus documents them |
| `prometheus_flags` | `[]` | further flags for the server |
| `prometheus_url` | the project's releases on GitHub | a mirror of them |

## How targets get there

Prometheus is configured to read every file in its targets directory, and
fleetreeve puts the files there:

1. A host with something to measure **offers** a target. With
   [`fleetreeve.node_exporter`](../fleetreeve.node_exporter) that
   happens by itself: the two modules are connected. Nothing is written
   on that host.
2. The Prometheus server **takes in** what is connected to it, and what
   your own manifests export with its tag (`prometheus_tag`). Each
   target becomes a file in `/etc/prometheus/targets.d`.
3. Prometheus notices the directory changed and starts scraping. No
   restart, no reload.

A new host is therefore scraped after it has run once and the server has
run after it: within the hour, with hosts running every half hour.

When a host leaves the inventory its export is gone at once, and at the
server's next run its file is removed: the directory holds only what
fleetreeve puts there, so a file added by hand does not stay either.

## Targets of your own

Anything that serves measurements can be exported with the type, from the
role that sets it up:

```yaml
resources:
  - fleetreeve.prometheus.target: "myapp-{{ .host.name }}"
    targets: ["{{ .host.name }}:8080"]
    job: myapp
    labels: {tier: production}
    export: prometheus
```

| | default | |
| --- | --- | --- |
| `targets` | required | addresses to scrape, as `host:port` |
| `job` | the title | what kind of thing this is: the `job` label of its measurements |
| `labels` | `{}` | further labels |
| `dir` | `prometheus_targets_dir` | the server's targets directory |

Put `{{ .host.name }}` in the title: two hosts exporting the same title
cannot both be collected. And build targets from the inventory, not from
facts; an exported resource does not see facts unless told to, for the
reason the page linked above gives.

Every Prometheus server takes in what the modules connect to it. For
targets of your own, several servers can each take their own share: give
them different `prometheus_tag`s and export with the one you mean. A host
that a server should not read: leave it out of the connection, on the
page *Connections* in the console or with `connections_off` in the
inventory.

## Alerts

Prometheus decides what an alert is; telling people is
[`fleetreeve.alertmanager`](../fleetreeve.alertmanager)'s work, which
this server finds by itself. Without one, alerts are only to be seen in Prometheus.

The rules that come with the module (`prometheus_host_rules`), for what
node_exporter measures:

| Alert | When | Severity |
| --- | --- | --- |
| `TargetDown` | a target has not answered for 5 minutes | critical |
| `DiskFull` | under 3% of a file system left, for 5 minutes | critical |
| `DiskAlmostFull` | under 10% left, for 15 minutes | warning |
| `OutOfInodes` | under 10% of a file system's file entries free, for 15 minutes | warning |
| `MemoryLow` | under 10% of memory available, for 15 minutes | warning |
| `LoadHigh` | load over twice the number of processors, for 30 minutes | warning |
| `ClockOff` | the clock is more than half a second off, for 15 minutes | warning |
| `Rebooted` | a host came up in the last ten minutes | info |

Rules of your own are files in `/etc/prometheus/rules.d`:

```yaml
resources:
  - file: /etc/prometheus/rules.d/shop.yaml
    source: files/shop.rules.yaml         # source, not template: rules are full of {{ }}
    validate: /usr/local/bin/promtool check rules %s
    require: file[/etc/prometheus/rules.d]
    notify: service[prometheus]
```

A host or module can bring its own to the Prometheus server by exporting
such a file with `export: prometheus`. Only what the configuration puts
in the directory stays there.

## Reaching its interface

Prometheus's interface has **no login**: whoever reaches the port can
read every measurement of every host, and query the server as hard as
they like. So by default it listens on the server itself only. To look
at it from your own machine without opening anything:

```sh
ssh -L 9090:127.0.0.1:9090 <server>        # then: http://localhost:9090
```

Programs on the server - Grafana, say - reach it at `127.0.0.1:9090` as
it is. To open it to a network, set

```yaml
prometheus_listen: ":9090"
```

and limit who gets there: a firewall rule for the addresses that need it
(`fleetreeve.firewalld.port` with `source`, `fleetreeve.ufw.port` with
`from`), or a
proxy in front that asks for a login. On a host without a firewall,
`:9090` is open to everyone who can reach the host.

## Things to know

- **Taking it off a host again.** Take the module out of the host's
  configuration (or the host out of the group that gets it) and the next
  run stops the service and removes the program, the unit, the
  configuration and the user. It takes fleetreeve 0.4.0. The data
  directory is kept when there is something in it; remove it yourself
  when the data may go.
- **The server has to reach what it scrapes.** `node_exporter` must
  listen on the network (`node_exporter_listen: ":9100"`, its default),
  and a firewall on the host must let the Prometheus server in on that
  port - for that server only, since the measurements have no login:
  `fleetreeve.firewalld.port` with `source`, or `fleetreeve.ufw.port`
  with `from`. This module does neither for you; the README of
  [`fleetreeve.node_exporter`](../fleetreeve.node_exporter) shows the
  three lines it takes.
- A host is addressed by its `address` in the inventory if it has one,
  and by its name otherwise. The Prometheus server must be able to
  resolve and reach that.
- `prometheus.yml` is checked by `promtool` before it replaces the old
  one; a mistake fails the run and leaves the running configuration
  alone. A change is read without restarting Prometheus.
- For another version, set `prometheus_version` and
  `prometheus_checksums` together; the checksums are in `sha256sums.txt`
  of the [release](https://github.com/prometheus/prometheus/releases).
  An archive that does not match is not unpacked.
- Measurements are in `/var/lib/prometheus`. They are not backed up, and
  for most uses need not be.
- No alerting and no dashboards: Alertmanager and Grafana are programs
  of their own. `prometheus_scrape_configs` and `prometheus_flags` are
  there for what this module does not cover.

Tested with three CentOS Stream 9 containers: two hosts exporting
themselves and a target of the type, and a third running Prometheus,
which then scraped all three; a changed setting read without a restart,
a refused configuration, a host leaving the inventory, and a file put in
the targets directory by hand. Not tried on Debian, though nothing in it
is specific to a distribution, and not on a real host.

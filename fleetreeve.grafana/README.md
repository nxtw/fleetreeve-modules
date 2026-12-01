# fleetreeve.grafana

Grafana, from Grafana's own package repository: installed, given an
administrator's password that is not `admin`, told where its data is,
and handed its dashboards as files.

```yaml
# site.yaml
include:
  - module: fleetreeve.grafana
    when: host.groups has "monitoring"
```

With [`fleetreeve.prometheus`](../fleetreeve.prometheus) on the same
host, one more line makes Prometheus offer itself as Grafana's data
source, and the dashboard "Hosts" that comes with this module has
something to show:

```yaml
# data/common.yaml
prometheus_grafana: grafana
```

Needs fleetreeve 0.1.6 or newer, on a host of the Red Hat or Debian family.

## Signing in

Grafana's interface listens **on the host itself only** until you decide
otherwise. From your own machine:

```sh
ssh -L 3000:127.0.0.1:3000 <host>          # then: http://localhost:3000
```

The user is `admin`. Its password was made up on the host at the first
run, and is in a file only root and Grafana can read:

```sh
sudo cat /etc/grafana/fleetreeve-admin-password
```

It is not in any report or log, and it is never `admin`. To choose it
yourself, set `grafana_admin_password` - in a secrets file, not in plain
data. A change of it is carried out on the running Grafana as well.
Changing the password *in Grafana* works too, and then holds until the
file next changes.

To open Grafana to a network:

```yaml
grafana_listen_address: ""        # every address of the host
```

It has a login, so this is a smaller step than opening Prometheus - but
it is plain HTTP: the password crosses the network readable. Put a proxy
with a certificate in front (`fleetreeve.nginx`, `fleetreeve.acme`) for
anything but a network you trust, and limit who reaches the port in the
firewall.

## Settings

| Variable | Default | |
| --- | --- | --- |
| `grafana_listen_address` | `127.0.0.1` | the address it listens on; `""` for all |
| `grafana_port` | `3000` | |
| `grafana_root_url` | | the address people reach it by, behind a proxy |
| `grafana_admin_user` | `admin` | |
| `grafana_admin_password` | | empty: made up on the host |
| `grafana_anonymous` | `false` | let people look without signing in |
| `grafana_settings` | `{}` | anything else, see below |
| `grafana_datasources` | `[]` | data sources of your own |
| `grafana_tag` | `grafana` | the tag of exported files this Grafana takes in |
| `grafana_hosts_dashboard` | `true` | the dashboard "Hosts" |
| `grafana_repo` | `true` | `false`: you provide the package `grafana` |

Any setting of `grafana.ini` goes in `grafana_settings`, named by its
section and key:

```yaml
grafana_settings:
  users_default_theme: light        # [users] default_theme
  smtp_enabled: "true"              # [smtp] enabled
  smtp_host: "localhost:25"
```

They reach Grafana through its environment (`/etc/grafana/fleetreeve.env`);
`grafana.ini` itself stays as the package delivers it. This module sets
a few itself: nobody can register an account, and nothing about the
installation is reported to Grafana Labs.

## Data sources

Three ways, which can be mixed:

- **Prometheus by export.** `prometheus_grafana: grafana` on the
  Prometheus host: it exports a data source, this module collects it. On
  the same host Grafana is pointed at `127.0.0.1`; from another host at
  the Prometheus host's address - which then has to listen there
  (`prometheus_listen`) and let Grafana's host through its firewall.
- **Your own**, in data, written as Grafana's provisioning files have them:

  ```yaml
  grafana_datasources:
    - name: Loki
      type: loki
      url: http://127.0.0.1:3100
  ```

- **Exported by anything else**: a `file` in
  `/etc/grafana/provisioning/datasources/` with `export: grafana`.

## Dashboards

Every `*.json` in `/var/lib/grafana/dashboards` is a dashboard. One
comes with the module: **Hosts** - which hosts answer, processor, memory,
load, file systems, network, disks and time since boot, for the hosts
Prometheus scrapes under the job `node` (what
[`fleetreeve.node_exporter`](../fleetreeve.node_exporter) exports).

Your own are files in your project:

```yaml
resources:
  - file: /var/lib/grafana/dashboards/shop.json
    source: files/shop.json           # source, not template: dashboards are full of {{ }}
    require: file[/var/lib/grafana/dashboards]
```

and a module or host can bring its own to whichever host runs Grafana,
by exporting such a file with `export: grafana`.

Dashboards from files can be looked at and tried out in Grafana, but a
change made there is not kept: export the JSON and put it in the file.
Dashboards people make in Grafana itself live in its database
(`/var/lib/grafana/grafana.db`), which this module leaves alone - back
it up (`fleetreeve.backup`).

## Things to know

- **Taking it off a host again.** Take the module out of a host's
  configuration and Grafana is stopped and its package removed, with the
  files fleetreeve wrote. Grafana's own data in `/var/lib/grafana` and
  `/etc/grafana`, with the administrator's password fleetreeve made up,
  stay. It takes fleetreeve 0.5.0.
- **The first start takes a while** - a minute on a fast disk, several on
  a slow one: Grafana builds its database in hundreds of steps. The run
  waits for it. The same happens once after an upgrade.
- **Upgrades** come with the system's package updates; the module
  installs the package and does not pin a version.
- **Grafana Enterprise** is in the same repository under another name
  and is not what this installs: the package is `grafana`, the open
  source edition.
- **Removing** the module from a host leaves Grafana installed and
  running; remove the package yourself.

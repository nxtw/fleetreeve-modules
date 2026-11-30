# fleetreeve.loki

[Loki](https://grafana.com/oss/loki/), from the project's own release:
the logs of your hosts in one place, to search and to read in Grafana
beside the measurements.

```yaml
# site.yaml
include:
  - module: fleetreeve.loki
    when: host.groups has "monitoring"
```

```yaml
# data/common.yaml
loki_grafana: grafana          # Grafana finds it, by export
```

| | |
| --- | --- |
| role `main` | the user `loki`, the binary in `/usr/local/bin`, its configuration in `/etc/loki/loki.yaml`, the service running and enabled |

Needs fleetreeve 0.1.6 or newer. The binary is fetched from the
project's release and checked against the checksum in this module before
it is installed; it runs as its own user. The release is a zip file, so
the host needs `unzip` or `python3` to open it.

This is one Loki on one host, with the logs in files on that host
(`/var/lib/loki`). That carries a good number of hosts; it is not a
cluster and does not keep logs in object storage.

## Getting logs into it

**Loki only keeps logs; something has to send them.** That is an agent on
each host - [Grafana Alloy](https://grafana.com/docs/alloy/latest/) is
the one its makers recommend - which reads the journal or log files and
pushes them to `http://<loki>:3100/loki/api/v1/push`. This module does
not install one. Until an agent sends, Loki is running and empty.

For agents on other hosts, Loki has to listen on the network; see below.

## In Grafana

```yaml
loki_grafana: grafana
```

With this, Loki offers itself as a data source named *Loki* to the
Grafana set up with [`fleetreeve.grafana`](../fleetreeve.grafana), which
collects that tag. A Loki that listens on its own host only is offered
as `127.0.0.1`, for a Grafana on the same host; one on the network, by
its host's `address` in the inventory or its name.

## Variables

| | default | |
| --- | --- | --- |
| `loki_listen` | `127.0.0.1:3100` | address and port. `:3100` for every address of the host |
| `loki_retention` | `744h` (31 days) | how long logs are kept. `"0"` keeps them for ever |
| `loki_data_dir` | `/var/lib/loki` | where the logs are kept |
| `loki_grafana` | not offered | a tag, usually `grafana`: see above |
| `loki_ingestion_rate_mb`, `loki_ingestion_burst_mb` | `8`, `16` | how much may come in per second and at once, in megabytes. Raise them when an agent reports that logs are refused (`429`) |
| `loki_log_level` | `warn` | what Loki says about itself |
| `loki_schema_from` | `2024-01-01` | the day from which logs are stored in this module's layout. **Never change it once Loki holds logs** |
| `loki_manage_config` | `true` | `false`: the configuration is a file of your own |
| `loki_version`, `loki_checksums` | 3.7.11 | another version needs its checksums |
| `loki_flags` | `[]` | further flags |
| `loki_url` | GitHub | a mirror of the releases |

## Reaching it

Loki has **no login**. Whoever reaches the port can read every log it
holds, and can write to it. So it listens on the host itself only. From
your own machine:

```sh
ssh -L 3100:127.0.0.1:3100 <host>
curl http://localhost:3100/ready
```

Agents on other hosts need it on the network:

```yaml
loki_listen: ":3100"
```

Then let only those hosts through the firewall - with firewalld,
[`fleetreeve.firewalld.port`](../fleetreeve.firewalld) with `source` -
or put a proxy in front that asks for a login. On a host without a
firewall, `:3100` is open to everyone who can reach the host. Logs hold
what your programs wrote down: names, addresses, now and then a password
that should not have been logged.

## Another version

Set the version and its checksums together. The checksums are in
`SHA256SUMS` of the
[release](https://github.com/grafana/loki/releases):

```yaml
loki_version: "3.7.12"
loki_checksums:
  amd64: <the line for loki-linux-amd64.zip>
  arm64: <the line for loki-linux-arm64.zip>
```

## Things to know

- **Taking it off a host again.** Take the module out of the host's
  configuration (or the host out of the group that gets it) and the next
  run stops the service and removes the program, the unit, the
  configuration and the user. It takes fleetreeve 0.4.0. The data
  directory is kept when there is something in it; remove it yourself
  when the data may go.
- **A configuration of your own:** with `loki_manage_config: false` this
  module leaves `/etc/loki/loki.yaml` to you. Declare it with `source:`
  and `notify: service[loki]`. `loki_listen` still decides what Grafana is
  told, so keep the two in agreement.
- **Disk.** Logs take room, and Loki stops taking them in when the disk
  is full. Watch `/var/lib/loki`; shorten `loki_retention` if it grows
  too large. Removing old logs is done a few hours after they are due.
- **A new configuration is checked first** (`loki -verify-config`): one
  that Loki would not start with is not put in place.
- **Loki is restarted** when its configuration changes; it does not
  re-read it while running. It writes what it holds before it stops.
- **Removing** the module from a host leaves Loki installed and running,
  with its logs; stop and remove it yourself.

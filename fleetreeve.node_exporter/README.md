# fleetreeve.node_exporter

[Prometheus node_exporter](https://github.com/prometheus/node_exporter):
a host's metrics - CPU, memory, disks, network - for Prometheus to
collect. Installed from the project's own release, verified by checksum,
and run as a user of its own. For any Linux with systemd, on amd64 or
arm64.

```yaml
# site.yaml
include:
  - module: fleetreeve.node_exporter
```

| | |
| --- | --- |
| role `main` | the user `node_exporter`, the binary in `/usr/local/bin`, the service running and enabled |

Metrics are then at `http://<host>:9100/metrics`.

## Variables

| | default | |
| --- | --- | --- |
| `node_exporter_version` | `1.13.1` | the release to install |
| `node_exporter_checksums` | those of 1.13.1 | the SHA-256 of that release's archives, per architecture |
| `node_exporter_listen` | `:9100` | address and port. `127.0.0.1:9100` to serve this host only |
| `node_exporter_flags` | `[]` | further flags: `["--collector.systemd"]` |
| `node_exporter_textfile_dir` | `/var/lib/node_exporter/textfile` | metrics of your own: files named `*.prom` that your jobs write here are served along |
| `node_exporter_url` | the project's releases on GitHub | a mirror of them, if hosts cannot reach GitHub |

## Another version

Set the version and its checksums together. The checksums are in
`sha256sums.txt` of the
[release](https://github.com/prometheus/node_exporter/releases):

```yaml
node_exporter_version: "1.14.0"
node_exporter_checksums:
  amd64: <the line for node_exporter-1.14.0.linux-amd64.tar.gz>
  arm64: <the line for node_exporter-1.14.0.linux-arm64.tar.gz>
```

An archive that does not match its checksum is not unpacked, and the
version that was running keeps running. That is also what happens when
the version is changed and the checksums are forgotten.

## Things to know

- **The metrics are open to whoever can reach the port**: there is no
  login. They say a good deal about the host. Open the port in the
  firewall for your Prometheus server only -
  `fleetreeve.firewalld.port` or `fleetreeve.ufw.port` (with `from`) -
  which this module does not do for you.
- It runs as the user `node_exporter`, with the system read-only to it.
- The host needs `curl` or `wget`, and `tar`, to fetch and unpack the
  archive.
- To have a job report something, write a file and move it into place,
  so that it is never read half-written:
  `echo 'backup_last_success 1767222000' > x.prom.tmp && mv x.prom.tmp /var/lib/node_exporter/textfile/backup.prom`.

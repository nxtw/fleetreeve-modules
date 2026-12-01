# fleetreeve.journald

The systemd journal: kept across reboots, and kept from filling the disk.
For any host with systemd.

```yaml
# site.yaml
include:
  - module: fleetreeve.journald
```

```yaml
# data/common.yaml  (optional)
journald_max_use: 2G
journald_max_age: 3month
```

| | default | |
| --- | --- | --- |
| `journald_storage` | `persistent` | `persistent`: on disk in `/var/log/journal`, kept across reboots. `volatile`: in memory only, gone at a reboot. `auto`: on disk only where that directory exists |
| `journald_max_use` | `1G` | the most space the journal may take; the oldest entries go first |
| `journald_keep_free` | journald's own rule | space to leave free on the journal's disk, e.g. `2G` |
| `journald_max_age` | none | drop entries older than this (`2week`, `1month`), however little space they take |
| `journald_forward_to_syslog` | `false` | also hand every entry to a syslog daemon, if you run one |
| `journald_settings` | `{}` | further settings for `[Journal]`, by the names in `man journald.conf` |

The settings go in a drop-in of their own
(`/etc/systemd/journald.conf.d/90-fleetreeve.conf`); the main file stays
the distribution's. A change restarts journald, which loses nothing:
what services log meanwhile is held for it.

- Without `persistent` a host that crashes takes the reason with it; that
  is why it is the default here even where the distribution's is not.
- `journalctl --disk-usage` shows what the journal takes now.
- Lowering `journald_max_use` removes old entries at once.

## Things to know

- **Taking it off a host again.** Take the module out of a host's
  configuration (or the host out of the group that gets it) and the next
  run removes what the module put there: services it set going are
  stopped, and the files, packages and accounts that fleetreeve created
  go. What was on the host before fleetreeve managed it is left. It
  takes fleetreeve 0.5.0.

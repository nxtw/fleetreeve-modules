# fleetreeve.updates

Automatic package updates, with the distribution's own tool:
`dnf-automatic` on the Red Hat family, `unattended-upgrades` on Debian
and Ubuntu.

```yaml
# site.yaml
include:
  - module: fleetreeve.updates
```

```yaml
# data/common.yaml  (optional)
updates_reboot: true
updates_reboot_time: "04:00"
```

| | |
| --- | --- |
| role `main` | the tool, its settings, and its timer or service switched on |

## Variables

| | default | |
| --- | --- | --- |
| `updates_type` | `all` | `all`: every update of the release. `security`: only updates marked as security fixes |
| `updates_reboot` | `false` | let the host reboot by itself when an update needs it (a new kernel, mostly) |
| `updates_reboot_time` | `03:30` | Debian and Ubuntu: when that reboot happens; `now` for right after the update |

## Things to know

- **Taking it off a host again.** Take the module out of a host's
  configuration (or the host out of the group that gets it) and the next
  run removes what the module put there: services it set going are
  stopped, and the files, packages and accounts that fleetreeve created
  go. What was on the host before fleetreeve managed it is left. It
  takes fleetreeve 0.5.0.
- **Without reboots, a new kernel is installed but not running.** Either
  allow them here, for hosts that may go away for a minute at night, or
  reboot them yourself; an update that is not running protects nothing.
- **`security` installs nothing on CentOS Stream**, whose packages are
  not marked as security fixes; neither are those of several other
  rebuilds. Use `all` there. On RHEL, Debian and Ubuntu it works as its
  name says.
- On the Red Hat family the reboot follows the update within minutes,
  and the update runs when `dnf-automatic.timer` fires: early in the
  morning, at a moment that differs per host. `updates_reboot_time` is
  for Debian and Ubuntu.
- Updates restart the services they replace. A database or anything else
  that should only restart at a moment you choose is better left out:
  exclude its packages in the tool's own configuration, which this
  module does not manage beyond the settings above.
- Hosts that update by themselves drift apart in versions for a few
  hours. For a fleet that must change all at once, do not use this.
- What was installed is in `/var/log/dnf.rpm.log`, or in
  `/var/log/unattended-upgrades/`.

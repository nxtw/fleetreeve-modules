# fleetreeve.sysctl

Kernel settings (sysctl): kept across reboots and applied at once.

```yaml
# site.yaml
include:
  - module: fleetreeve.sysctl
```

```yaml
# data/common.yaml
sysctl:
  net.ipv4.ip_forward: 1
  vm.swappiness: 10
```

Or one setting, in the role that needs it:

```yaml
resources:
  - fleetreeve.sysctl.setting: net.ipv4.ip_forward
    value: 1
    before: service[wg-quick@wg0]
```

| | |
| --- | --- |
| role `main` | the settings in `sysctl`, in `/etc/sysctl.d/90-fleetreeve.conf` |
| type `fleetreeve.sysctl.setting` | one setting, titled by its name, in a file of its own; parameters `value` and `ensure` |

## Things to know

- **Taking it off a host again.** A `fleetreeve.sysctl.setting` that
  leaves the configuration has its file in `/etc/sysctl.d` removed; the
  running kernel keeps the value until the next boot. It takes
  fleetreeve 0.5.0.
- A setting is applied the moment its file changes, and the kernel reads
  the files again at every boot.
- Only fleetreeve's own files are applied, never all of `/etc/sysctl.d`:
  that would also undo what someone changed by hand for a reason.
- **Removing a setting does not put the old value back.** Take a name out
  of `sysctl`, or set `ensure: absent`, and it is gone from the file; the
  running kernel keeps the value until it is set otherwise or the host
  reboots.
- A name the kernel does not know, or a value it refuses, fails the run
  with the kernel's message.
- Files are read in the order of their names, the last one winning. A
  setting in both the variable and the type gets the type's value.

# fleetreeve.logrotate

Log rotation: logrotate itself, and rules for your own log files as
resources.

```yaml
# site.yaml
include:
  - module: fleetreeve.logrotate

resources:
  - fleetreeve.logrotate.rule: myapp          # in the role that installs myapp
    paths: [/var/log/myapp/*.log]
    frequency: daily
    keep: 14
    postrotate: systemctl kill -s HUP myapp.service
    require: package[logrotate]
```

Or from data:

```yaml
logrotate_rules:
  - name: myapp
    paths: [/var/log/myapp/*.log]
    keep: 14
```

| | |
| --- | --- |
| role `main` | the package, its daily timer, and the rules in `logrotate_rules` |
| type `fleetreeve.logrotate.rule` | a rule for a set of log files, titled by a name of your choosing, in `/etc/logrotate.d/<name>` |

Each rule, as an entry of `logrotate_rules` or as parameters of the type:

| | default | |
| --- | --- | --- |
| `name` | required | the rule's name (the type's title) |
| `paths` | required | the log files, as paths or patterns |
| `frequency` | `weekly` | `daily`, `weekly`, `monthly` or `yearly` |
| `keep` | `4` | how many rotated files to keep |
| `compress` | `true` | compress rotated files; the newest one at the rotation after, so a program still writing to it is not cut off |
| `max_size` | | also rotate when a file is larger than this (`100M`), whatever its age |
| `create` | | make a new, empty log after rotating, as `mode owner group` (`0640 myapp adm`). Empty: the program makes its own |
| `copytruncate` | `false` | copy the log and empty the original, for a program that cannot be told to reopen its log. A few lines may be lost |
| `postrotate` | | a command to run after rotating, usually to tell the program to reopen its log |
| `ensure` | `present` | `absent` removes the rule |

## Things to know

- **Taking it off a host again.** Take the module out of a host's
  configuration (or the host out of the group that gets it) and the next
  run removes what the module put there: services it set going are
  stopped, and the files, packages and accounts that fleetreeve created
  go. What was on the host before fleetreeve managed it is left. It
  takes fleetreeve 0.5.0.
- **A program keeps writing to the file it has open.** After a rotation
  that is the rotated file, unless the program is told to reopen its log
  (`postrotate`) or the file is emptied in place (`copytruncate`). One of
  the two is needed for nearly every program that writes its own log.
- A missing log file is not an error, and an empty one is not rotated.
- logrotate reads a rule before it replaces the old one; a mistake fails
  the run with logrotate's message.
- Programs installed from packages bring their own rules. Do not make a
  second rule for the same files: logrotate refuses duplicates.
- Programs that log to the journal need none of this; see
  [`fleetreeve.journald`](../fleetreeve.journald).
- `logrotate --debug /etc/logrotate.conf` on the host shows what the next
  run would do.

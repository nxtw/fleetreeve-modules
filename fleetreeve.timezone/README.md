# fleetreeve.timezone

The time zone of a host.

```yaml
# site.yaml
include:
  - module: fleetreeve.timezone
```

```yaml
# data/common.yaml
timezone: Europe/Amsterdam
```

| | default | |
| --- | --- | --- |
| `timezone` | `UTC` | a name from the time zone database; `timedatectl list-timezones` lists them |

`/etc/localtime` is made a link to the zone's file, and on Debian and
Ubuntu `/etc/timezone` gets the name. A name that does not exist fails
the run and leaves the zone as it was.

Programs read the time zone when they start: a service that was running
keeps the old one until it is restarted. UTC, the default, is the usual
choice for servers - logs of different hosts then line up, and there is
no hour that happens twice a year.

## Things to know

- **Taking it off a host again.** Take the module out of a host's
  configuration and the host keeps the time zone it was given: what it
  was before is not known. It takes fleetreeve 0.5.0.

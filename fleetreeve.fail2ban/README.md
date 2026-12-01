# fleetreeve.fail2ban

[fail2ban](https://github.com/fail2ban/fail2ban): an address that keeps
failing to log in is shut out by the firewall for a while. For the Red Hat
family and for Debian and Ubuntu.

```yaml
# site.yaml
include:
  - module: fleetreeve.fail2ban
```

```yaml
# data/common.yaml  (optional)
fail2ban_bantime: 1d
fail2ban_ignore: [10.0.0.0/8, 203.0.113.7]
```

| | |
| --- | --- |
| role `main` | the package, the jails in `fail2ban_jails` with the limits below, the service running and enabled |

## Variables

| | default | |
| --- | --- | --- |
| `fail2ban_jails` | `[sshd]` | what is watched, by the names fail2ban gives its jails (`ls /etc/fail2ban/filter.d`) |
| `fail2ban_maxretry` | `5` | this many failures ... |
| `fail2ban_findtime` | `10m` | ... within this time ... |
| `fail2ban_bantime` | `1h` | ... shut an address out for this long |
| `fail2ban_ignore` | `[]` | addresses and networks that are never shut out, besides the host itself |
| `fail2ban_banaction` | the distribution's way | how addresses are shut out, by the name of a fail2ban action: `ufw` if you use [`fleetreeve.ufw`](../fleetreeve.ufw) |
| `fail2ban_extra` | `""` | further text for the configuration, as it is: a jail with settings of its own, for instance |

## Things to know

- **Taking it off a host again.** Take the module out of a host's
  configuration (or the host out of the group that gets it) and the next
  run removes what the module put there: services it set going are
  stopped, and the files, packages and accounts that fleetreeve created
  go. What was on the host before fleetreeve managed it is left. It
  takes fleetreeve 0.5.0.
- **Put your own addresses in `fail2ban_ignore`**: the network you work
  from, and the fleetreeve server if it reaches hosts over SSH. A few
  mistyped passwords should not lock you out of your own host.
- **On the Red Hat family it bans through firewalld**, which has to be
  running: use [`fleetreeve.firewalld`](../fleetreeve.firewalld). The
  package comes from EPEL, which this module adds.
- **On Debian and Ubuntu it bans with nftables**, which those come with.
  With ufw in use, set `fail2ban_banaction: ufw` so that the two do not
  each keep their own rules.
- It reads the journal, where sshd and most services log on current
  systems. A jail for a program that only writes a log file needs
  `backend` and `logpath` of its own, in `fail2ban_extra`.
- It is a help against guessing, not a replacement for keys:
  [`fleetreeve.sshd`](../fleetreeve.sshd) can turn password logins off
  altogether, which leaves little to guess.
- `fail2ban-client status sshd` shows who is shut out;
  `fail2ban-client set sshd unbanip <address>` lets one back in.

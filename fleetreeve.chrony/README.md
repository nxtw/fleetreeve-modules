# fleetreeve.chrony

Time synchronisation with [chrony](https://chrony-project.org): where a
host gets its time from. For the Red Hat family and for Debian and
Ubuntu.

```yaml
# site.yaml
include:
  - module: fleetreeve.chrony
```

```yaml
# data/common.yaml  (optional: without it hosts follow pool.ntp.org)
chrony_pools: []
chrony_servers: [ntp1.example.com, ntp2.example.com]
```

| | |
| --- | --- |
| role `main` | the package, `chrony.conf` written from the variables below, the service running and enabled |

## Variables

| | default | |
| --- | --- | --- |
| `chrony_pools` | `[pool.ntp.org]` | pools of time servers; one name gives several servers |
| `chrony_servers` | `[]` | single servers, such as your own |
| `chrony_options` | `iburst` | options for every pool and server. `iburst` gets the first time within seconds |
| `chrony_allow` | `[]` | networks this host serves time to (`10.0.0.0/8`); none by default |
| `chrony_extra` | `""` | further lines for `chrony.conf`, as they are |

## Things to know

- **Taking it off a host again.** Take the module out of a host's
  configuration (or the host out of the group that gets it) and the next
  run removes what the module put there: services it set going are
  stopped, and the files, packages and accounts that fleetreeve created
  go. What was on the host before fleetreeve managed it is left. It
  takes fleetreeve 0.5.0.
- `chrony.conf` is written as a whole: what the distribution or someone
  put in it is replaced. It is the usual configuration - step the clock
  only at start, slew it afterwards, keep the hardware clock in step.
- chronyd reads the new file before it replaces the old one; a line it
  does not understand fails the run and the running configuration stays.
- With both lists empty the run fails: a clock that follows nothing
  drifts.
- Serving time (`chrony_allow`) also needs UDP port 123 open in the
  firewall, which this module does not do.
- On a virtual machine, check that the hypervisor is not also setting
  the guest's clock; two masters make it jump.
- `chronyc tracking` and `chronyc sources` on the host show how it is
  doing.

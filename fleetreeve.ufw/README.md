# fleetreeve.ufw

The firewall on Debian and Ubuntu ([ufw](https://launchpad.net/ufw)),
with open ports as resources of their own. On the Red Hat family use
[`fleetreeve.firewalld`](../fleetreeve.firewalld).

```yaml
# site.yaml
include:
  - module: fleetreeve.ufw
    when: facts.os.family == "debian"

resources:
  - fleetreeve.ufw.port: 443/tcp            # in the role that listens there
    require: package[ufw]

  - fleetreeve.ufw.port: 5432/tcp
    from: 10.0.0.0/8                    # only from this network
    require: package[ufw]
```

```yaml
# data/groups/web.yaml
ufw_allow: [22/tcp, 80/tcp, 443/tcp]
```

| | |
| --- | --- |
| role `main` | the package, what happens to traffic no rule mentions, the ports in `ufw_allow`, and the firewall switched on, now and at boot |
| type `fleetreeve.ufw.port` | a port, titled `<port>/<protocol>` (`8080/tcp`, `53/udp`, a range as `6000:6007/tcp`); parameters `ensure` (`open`, `closed`) and `from` |

## Variables

| | default | |
| --- | --- | --- |
| `ufw_allow` | `[22/tcp]` | ports open to everyone |
| `ufw_incoming` | `deny` | what happens to incoming traffic no rule allows: `deny` (no answer), `reject` (refused) or `allow` |
| `ufw_outgoing` | `allow` | and to outgoing traffic |

## Things to know

- **Taking it off a host again.** A `fleetreeve.ufw.port` that leaves
  the configuration has its rule removed, on a host where fleetreeve
  made it. Taking the module itself off a host disables ufw where
  fleetreeve enabled it, and removes the package where fleetreeve
  installed it. It takes fleetreeve 0.5.0.
- **Keep SSH in `ufw_allow`**, or allow it some other way, before the
  firewall goes on: with it gone, the next run is the last one that
  reaches the host. The default has it. If sshd listens on another port,
  put that one in.
- The ports are allowed first and the firewall switched on after, so a
  host does not lose its connection in between.
- `ufw_allow` is not the whole list of open ports: taking a port out of
  it leaves the rule in place. Close a port with the type and
  `ensure: closed`. Rules made by hand are left alone as well.
- **Docker goes around ufw.** A port a container publishes is reachable
  whatever is set here; see the docker module.
- IPv6 follows IPv4: ufw makes both rules.
- `ufw status verbose` on the host shows what is in force.

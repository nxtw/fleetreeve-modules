# fleetreeve.hostname

The host name of a host: by default the name it has in your inventory.

```yaml
# site.yaml
include:
  - module: fleetreeve.hostname
```

| | default | |
| --- | --- | --- |
| `hostname` | the host's name in the inventory | set it per host (`data/hosts/<name>.yaml`) where the two should differ |

The name is set with `hostnamectl`, for the running system and in
`/etc/hostname` for the next boot. It needs systemd.

- The name is taken as it is written in the inventory. A host listed
  there by its full name (`web1.example.com`) gets the full name.
- `/etc/hosts` is not changed.
- Do not set `hostname` in `data/common.yaml`: every host would get the
  same name.
- A host that pulls from a fleetreeve server is known there by the name
  it was enrolled with; changing its host name does not change that.

## Things to know

- **Taking it off a host again.** Take the module out of a host's
  configuration and the host keeps the name it was given: what it was
  called before is not known. It takes fleetreeve 0.5.0.

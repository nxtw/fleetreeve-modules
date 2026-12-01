# fleetreeve.homeassistant

[Home Assistant](https://www.home-assistant.io) on a host, as its official
container: the version you name, the devices you hand it, and - if you
want them managed - `configuration.yaml` and `secrets.yaml` from your
data. For any host the [docker module](../fleetreeve.docker) supports.

**It needs `fleetreeve.docker`** in the same project, from v0.6.0 of this
repository or newer: Home Assistant runs as a Compose project of that
module.

```yaml
# site.yaml
include:
  - module: fleetreeve.docker
  - module: fleetreeve.homeassistant
    when: host.groups has "homeassistant"
```

```yaml
# data/groups/homeassistant.yaml
homeassistant_version: "2026.11.1"
homeassistant_timezone: Europe/Amsterdam
homeassistant_open_port: true            # with firewalld: let your network reach it
homeassistant_devices:
  - /dev/serial/by-id/usb-ITead_Sonoff_Zigbee_3.0_USB_Dongle_Plus-if00-port0
```

After the first run Home Assistant is at `http://<host>:8123`, where it
asks you to make the first account. **Do that at once**: until someone
has, whoever reaches that page can.

| | |
| --- | --- |
| role `main` | the image, Home Assistant's container, and what is listed below when you set it |

The module has no types.

## Variables

| | default | |
| --- | --- | --- |
| `homeassistant_version` | `stable` | the image's tag. Name a release to decide yourself when it changes, see [Versions](#versions) |
| `homeassistant_timezone` | the host's | e.g. `Europe/Amsterdam` |
| `homeassistant_network` | `host` | `host`: Home Assistant uses the host's network, which is how it finds devices on yours. `bridge`: it gets a network of its own and only its port is published; discovery then does not work |
| `homeassistant_port` | `8123` | with `bridge`: the port on the host. With `host` it listens on 8123 |
| `homeassistant_open_port` | `false` | with `host` and firewalld running: open 8123 in the firewall. With `bridge`, Docker opens the published port itself, whatever firewalld says |
| `homeassistant_devices` | `[]` | devices handed to the container, by their path on the host; `host-path:path-inside` to give one another name inside |
| `homeassistant_bluetooth` | `false` | let it use the host's Bluetooth (through D-Bus) |
| `homeassistant_privileged` | `false` | run the container with all of the host's devices and rights. Home Assistant's own instructions do this; here it is off, and `homeassistant_devices` gives it what it needs instead |
| `homeassistant_configuration` | `""` | `configuration.yaml`, as text in your data |
| `homeassistant_configuration_file` | `""` | or: a file of yours that is copied as it is, by its full path on the server (`/srv/fleetreeve/files/homeassistant.yaml`). With neither, the file is left to Home Assistant and to you |
| `homeassistant_secrets` | `{}` | `secrets.yaml`, as names and values. Empty: not managed |
| `homeassistant_dir` | `/opt/homeassistant` | its directory. Everything Home Assistant keeps is in `config` inside it |
| `homeassistant_ensure` | `present` | `absent` stops and removes the container. What is in `config` stays |
| `homeassistant_image` | `ghcr.io/home-assistant/home-assistant` | where the image comes from |
| `homeassistant_pull_timeout` | `1800` | seconds the image may take to download |

## What fleetreeve manages, and what it leaves to Home Assistant

Home Assistant configures itself: nearly everything you set up in its
interface - integrations, devices, dashboards, users, automations made
there - it writes to its own files under `config`, mostly in
`config/.storage`. **This module does not touch those.** It manages what
is around them:

- **The container**: which version runs, on which network, with which
  devices. A change in any of these makes the container anew; the
  `config` directory is outside it and stays.
- **`configuration.yaml`, only if you ask for it**, in one of two ways.
  It is then written as a whole, and what someone changes in the file by
  hand is put back at the next run. Otherwise Home Assistant creates the
  file itself on its first start, with its defaults, for you to edit
  there.
- **`secrets.yaml`, only if you set `homeassistant_secrets`.** Readable by
  root only, and its values are never shown in a plan or a report. Keep
  them encrypted in your data like any secret.

A change in either file restarts Home Assistant, which is when it reads
them: expect it to be away for half a minute.

**As text in your data**, for a configuration without Home Assistant's
own templates:

```yaml
homeassistant_secrets:
  home_latitude: 52.37
  mqtt_password: not-in-plain-text-please
homeassistant_configuration: |
  default_config:
  homeassistant:
    name: Home
    latitude: !secret home_latitude
  logger:
    default: warning
```

**As a file**, for one with templates in it. Home Assistant's templates
are written with the same braces as fleetreeve's, and text in your data
is read by fleetreeve first, which would take them for its own. A file
is copied as it is:

```yaml
homeassistant_configuration_file: /srv/fleetreeve/files/homeassistant.yaml
```

```yaml
# /srv/fleetreeve/files/homeassistant.yaml
default_config:
template:
  - sensor:
      - name: "Outside, felt"
        state: "{{ states('sensor.outside_temperature') | float(0) - 2 }}"
```

Give the path in full, as the server sees it: with the server in a
container that is the same path, since your configuration directory is
mounted there under its own name. Use one of the two ways, not both.

Things to know about a managed `configuration.yaml`:

- It is not checked before it is written. With a mistake in it Home
  Assistant starts in its recovery mode and says what is wrong in its
  interface and its log (`docker logs homeassistant`); correct it and run
  again.
- Home Assistant's own default file includes `automations.yaml`,
  `scripts.yaml` and `scenes.yaml`, which it creates along with it. If
  yours includes files, they must exist: start without managing the file
  once, or leave the includes out until the files are there.
- **Stopping to manage a file removes it.** Take away the variable for
  `configuration.yaml` or `secrets.yaml` and fleetreeve removes the file
  it wrote, as it does with anything it created that leaves your
  configuration. Home Assistant then makes a default
  `configuration.yaml` again at its next start. Copy the file first if
  you want to carry on from it by hand.

## Versions

Home Assistant brings out a release every month, with fixes in between.

- With a release named (`"2026.11.1"`), nothing changes until you change
  the variable. Then the new image is fetched and the container made
  anew from it at the next run. This is the way to decide when an
  upgrade happens, and to read the release notes first.
- With `stable`, the default, a host gets whatever is stable when the
  module first runs there, **and stays on that**: a newer image under the
  same tag is not noticed. It is a way to start, not a way to stay
  current.
- Going back to an older release is not something Home Assistant
  promises to survive: it may have changed its own files for the newer
  one. Make a backup in Home Assistant before a larger step.

The image is large (well over a gigabyte to unpack). It is fetched in a
step of its own, which may take `homeassistant_pull_timeout` seconds.

## Devices

A USB stick for Zigbee, Z-Wave or the like is handed over by its path.
Use the name under `/dev/serial/by-id/`, which stays the same whichever
port it is in; `/dev/ttyUSB0` may be another device after a reboot.

```yaml
homeassistant_devices:
  - /dev/serial/by-id/usb-ITead_Sonoff_Zigbee_3.0_USB_Dongle_Plus-if00-port0
```

The device must be there when the container starts; a stick that is not
plugged in keeps Home Assistant from starting.

## Things to know

- **Taking it off a host again.** Take the module out of a host's
  configuration and the container is stopped and removed, with its image
  and the firewall port fleetreeve opened. The configuration directory
  is data and stays; remove it yourself when it may go. It takes
  fleetreeve 0.5.0.
- **No backups are made.** Use Home Assistant's own (Settings, System,
  Backups), and keep copies of `config` away from the host.
- **No add-ons.** Those belong to Home Assistant OS; with the container
  you run such programs yourself, as further Compose projects with the
  docker module.
- `homeassistant_ensure: absent` removes the container and its
  `compose.yaml`. `config`, with all Home Assistant knows, stays; remove
  `homeassistant_dir` yourself when it may go. Setting it to `present`
  again brings Home Assistant back as it was.
- The first account is made in the interface, not here.
- For access from outside your network, put a reverse proxy with TLS in
  front and tell Home Assistant about it (`http:` with
  `use_x_forwarded_for` and `trusted_proxies` in `configuration.yaml`).

Tested by applying it in containers of CentOS Stream 9 and Debian 12:
a first start until Home Assistant answers, with a device, a time zone,
`configuration.yaml` and `secrets.yaml`; changes to both files; a
configuration from a file with Home Assistant's templates in it; another
version; the bridge network on another port; and removal with the
configuration kept. Not tried with a real USB device, Bluetooth, or
firewalld.

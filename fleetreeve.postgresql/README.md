# fleetreeve.postgresql

PostgreSQL: the server as your distribution packages it, its settings,
who may connect, and roles and databases as resources. For the Red Hat
family and for Debian and Ubuntu.

```yaml
# site.yaml
include:
  - module: fleetreeve.postgresql
    when: host.groups has "db"
```

```yaml
# data/groups/db.yaml
postgresql_settings:
  listen_addresses: "*"
  password_encryption: scram-sha-256
  max_connections: 200
  shared_buffers: 2GB
postgresql_access:
  - host myapp myapp 10.0.0.0/8 scram-sha-256
postgresql_roles:
  - name: myapp
    password: "..."                  # encrypted in your data
postgresql_databases:
  - name: myapp
    owner: myapp
```

| | |
| --- | --- |
| role `main` | the package, the data directory, the service; then what the variables below list |
| type `fleetreeve.postgresql.setting` | a server setting, titled by its name; parameter `value` |
| type `fleetreeve.postgresql.role` | a role (a login), titled by its name |
| type `fleetreeve.postgresql.database` | a database, titled by its name; parameter `owner` |
| type `fleetreeve.postgresql.access` | the block of lines this module keeps in `pg_hba.conf`; one per server |

The types can be used on their own in the role of a program that needs a
database, next to the rest of it:

```yaml
resources:
  - fleetreeve.postgresql.role: myapp
    password: "{{ .myapp_db_password }}"
    require: service[postgresql]
  - fleetreeve.postgresql.database: myapp
    owner: myapp
    require: fleetreeve.postgresql.role[myapp]
```

## Variables

| | default | |
| --- | --- | --- |
| `postgresql_settings` | `{}` | server settings by name, as `postgresql.conf` takes them |
| `postgresql_restart` | `true` | restart the server when a changed setting needs it |
| `postgresql_access` | `[]` | lines for `pg_hba.conf`: type, database, role, address, method |
| `postgresql_roles` | `[]` | roles: `name`, `password`, `login` (default true), `superuser`, `createdb`, `ensure` |
| `postgresql_databases` | `[]` | databases: `name`, `owner`, `ensure` |

## Settings

Settings are made with `ALTER SYSTEM`, which PostgreSQL keeps in a file of
its own in the data directory. That works the same on every distribution
and version, and leaves the distribution's `postgresql.conf` alone; a
setting made here wins over one in that file.

- Most settings take effect at once. A few - `listen_addresses`,
  `max_connections`, `shared_buffers` among them - only when the server
  starts. With `postgresql_restart: true` the server is restarted when
  one of those changed, **which ends every connection to it**. Set it to
  `false` to restart at a moment you choose; the new value waits until
  then, and `select name from pg_settings where pending_restart` in the
  database lists what is waiting.
- A name PostgreSQL does not know, or a value it refuses, fails the run
  with PostgreSQL's message and changes nothing.
- **Taking a setting out of `postgresql_settings` leaves it as it is.**
  To put one back to the server's default, use the type with
  `ensure: absent`.
- Write a value as the file would have it: `2GB`, `500ms`, `on`.

## Who may connect

`postgresql_access` is kept as one marked block at the top of
`pg_hba.conf`. PostgreSQL uses the first line that fits a connection, so
these come before the distribution's own lines, which stay below.

- The file is edited by a process running as the `postgres` user, whose
  file it is, not by root: its directory belongs to that user, and root
  writing there by name could be pointed elsewhere with a link.
- After writing the file PostgreSQL is asked whether it can use every
  line. If not, the file is put back as it was and the run fails with
  the line in question: a slip does not lock anyone out.
- A line here only says who *may* connect. To be reachable from other
  hosts the server must also listen there (`listen_addresses`) and the
  firewall must let port 5432 through, which this module does not do:
  `fleetreeve.firewalld.port`, or `fleetreeve.ufw.port` with `from`.
- Prefer `scram-sha-256` as the method. Older PostgreSQL versions (13,
  on the Red Hat family 9) store passwords as `md5` unless
  `password_encryption: scram-sha-256` is set *before* the roles get
  their passwords, as in the example above.

## Roles and databases

- **A password is set when the one in your data changes**, not when
  someone changes it in the database: PostgreSQL keeps a password as a
  hash that cannot be compared with yours. What was last set is
  remembered as a hash in `/var/lib/fleetreeve/postgresql/`, readable by
  root only.
- Passwords reach the database on standard input, never on a command
  line, and are not shown in a plan or a report.
- `ensure: absent` on a database **drops it, with everything in it**. On
  a role it drops the role, unless it still owns something - PostgreSQL
  then says what.
- Taking a role or database out of your data leaves it in the server.
- Names are lower-case letters, digits and `_`. The server's own
  (`postgres`, `template0`, `template1`) are refused.
- Privileges inside a database - who may read which table - are not
  managed here; that belongs with the schema, to the program that owns
  it.

## Things to know

- **Databases and roles stay.** A `fleetreeve.postgresql.database` or
  `.role` that leaves the configuration is left on the host with what is
  in it: it is data. Only `ensure: absent`, or `remove: all` on the
  resource, drops it. A `.setting` goes back to the server's default and
  an `.access` block is taken out of `pg_hba.conf`. Taking the module
  off a host stops the server and removes the packages fleetreeve
  installed; the data directory stays. It takes fleetreeve 0.5.0.
- The version is the one your distribution packages. Upgrading to a new
  major version is a job of its own (`pg_upgrade`), not done here.
- Nothing is backed up. Dump databases in
  [`fleetreeve.backup`](../fleetreeve.backup)'s `backup_before`:
  `runuser -u postgres -- pg_dumpall > /var/backups/postgresql.sql`.
- On the Red Hat family the data directory is `/var/lib/pgsql/data`; on
  Debian and Ubuntu `/var/lib/postgresql/<version>/main`.

Tested by applying it in containers of CentOS Stream 9 (PostgreSQL 13)
and Debian 12 (PostgreSQL 15): settings with and without a restart,
logging in with a role's password over the network address, a changed
password, a refused access rule taken back, and removing a setting, a
role and a database.

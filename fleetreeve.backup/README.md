# fleetreeve.backup

Backups with [restic](https://restic.net): encrypted, to storage of your
choosing, every night, with old ones thinned out. For the Red Hat family
and for Debian and Ubuntu.

```yaml
# site.yaml
include:
  - module: fleetreeve.backup
```

```yaml
# data/common.yaml
backup_repository: "sftp:backup@nas.example.com:/backups/{{ .host.name }}"
backup_password: "..."               # encrypted in your data - and kept somewhere else as well
backup_paths: [/etc, /home, /srv, /var/lib/myapp]
backup_exclude: ["/home/*/.cache"]
```

| | |
| --- | --- |
| role `main` | restic, `/etc/fleetreeve-backup` with what it needs, the script `/usr/local/sbin/fleetreeve-backup`, and a timer that runs it |

## Variables

| | default | |
| --- | --- | --- |
| `backup_repository` | required | where backups go, as restic names it: `sftp:user@host:/path`, `s3:https://s3.example.com/bucket/web1`, `b2:bucket:web1`, `rest:https://...`, or a directory |
| `backup_password` | required | what the backups are encrypted with |
| `backup_env` | `{}` | what the storage needs, as environment variables: `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `B2_ACCOUNT_ID`, ... |
| `backup_paths` | `/etc`, `/home`, `/root`, `/srv` | what is backed up. Paths that do not exist on a host are skipped |
| `backup_exclude` | `[]` | what is left out, as paths or patterns |
| `backup_schedule` | `*-*-* 02:30:00` | when, as systemd writes times |
| `backup_spread` | `30m` | start up to this much later, so that hosts do not all begin at once |
| `backup_keep` | 7 daily, 4 weekly, 6 monthly | how many backups to keep of each kind: `last`, `hourly`, `daily`, `weekly`, `monthly`, `yearly` |
| `backup_before` | | a command to run first; if it fails there is no backup |
| `backup_after` | | a command to run after a backup that succeeded |

## Things to know

- **Taking it off a host again.** Take the module out of a host's
  configuration (or the host out of the group that gets it) and the next
  run removes what the module put there: services it set going are
  stopped, and the files, packages and accounts that fleetreeve created
  go. What was on the host before fleetreeve managed it is left. It
  takes fleetreeve 0.5.0. The repository with your backups is not on the
  host and is not touched.
- **Without the password the backups are noise.** It is not kept in the
  repository and cannot be recovered. Keep a copy somewhere that does
  not depend on the hosts being backed up - not only in the data that
  fleetreeve itself reads from one of them.
- **Give each host a repository of its own**, as in the example, or at
  least know that hosts sharing one can read each other's backups: they
  share its password.
- **A host can delete its own backups**: it has to, to thin them out.
  Someone who takes over the host can therefore remove them too. If that
  matters, use storage that keeps what was deleted for a while (object
  lock, snapshots on the NAS), or an append-only repository with the
  thinning done elsewhere.
- The repository is made at the first backup if it is not there yet.
- **Databases are not safe to copy as files.** Dump them first:

  ```yaml
  backup_before: "runuser -u postgres -- pg_dumpall > /var/backups/postgresql.sql"
  backup_paths: [/etc, /home, /srv, /var/backups]
  ```

  The script runs with a umask of 077, so a file made this way is
  readable by root only - a dump holds everything in the database,
  password hashes included. A file that was already there keeps the
  permissions it had: check one made before version 0.1.1 of this
  module (`chmod 600`).

- Only the file systems the paths are on are followed: something mounted
  below one of them is not backed up unless it is listed itself.
- The password and the storage's keys are in `/etc/fleetreeve-backup/env`,
  readable by root only, and never shown in a plan or a report.
- With [`fleetreeve.node_exporter`](../fleetreeve.node_exporter) on the
  host, each successful backup writes the metric
  `fleetreeve_backup_last_success_timestamp_seconds`. Alert when it is
  older than two days: a backup that silently stopped is the usual way
  to have none.
- For `sftp:`, root on the host needs a key the storage accepts
  (`/root/.ssh`), and the storage's host key in root's `known_hosts`.

## Using it by hand

```sh
sudo systemctl start fleetreeve-backup          # a backup now
sudo journalctl -u fleetreeve-backup            # what the last ones did
sudo -i
. /etc/fleetreeve-backup/env                    # then restic works as documented:
restic snapshots
restic restore latest --target /tmp/restore --include /etc/nginx
```

**Try a restore before you need one.** A backup nobody has restored from
is a hope.

Tested by applying it in containers of CentOS Stream 9 and Debian 12
with a repository in a directory: backups started as the timer starts
them, a restore compared with the original, exclusions, thinning out, a
failing command before, and secrets with awkward characters. Not tried
against remote storage.

# Backups

Every night `bin/backup` sends an encrypted backup of the site to a bunny.net storage zone. The backup holds:

- the database (`storage/production.sqlite3`), copied with SQLite's backup command, so the copy is sound even while the site is writing to it, then checked with `PRAGMA integrity_check`
- the uploaded files (Active Storage's `storage/xx/yy/…`)
- the release's `REVISION`

The Solid Queue database isn't backed up. Its jobs don't last, and `bin/rails db:prepare` makes a new one.

Backups are encrypted with [age](https://age-encryption.org) before they leave the server. The server only has the public key, so it can't read them back. The private key is kept off the server. Without it the backups can't be restored, so keep two copies.

Each night's backup goes in `daily/`. Sunday's also goes in `weekly/`, and the 1st of the month's in `monthly/`. The script keeps the newest 14 daily, 8 weekly and 12 monthly backups, and only deletes old ones after the new one has uploaded. Each run posts "💾 Backup done" or "❌ Backup failed" to an XMPP room through Prosody's `mod_slack_webhooks`, and prints the same line.

The code is plain Ruby in `lib/backup/` and doesn't load Rails, so backups keep running even if a release breaks the app.

## Setting up the server

1. `pkg_add age`
2. Create `/var/castlebarac/shared/backup.env`, owned by the app's user, with mode 600:

   ```sh
   BUNNY_HOST=...           # the zone's storage endpoint, e.g. storage.bunnycdn.com
   BUNNY_ZONE=...           # the zone's name
   BUNNY_PASSWORD=...       # the zone's password, from FTP & API Access
   AGE_RECIPIENT=age1...    # the public key
   BACKUP_WEBHOOK_URL=...   # a mod_slack_webhooks URL; leave it out to only print
   ```

   Anything after a space and `#` is a comment. Environment variables of the same names take precedence, and `BACKUP_ENV_FILE` points at a different file.

3. Run it once by hand and check the message arrives:

   ```sh
   /var/castlebarac/current/bin/backup
   ```

4. Add it to the app user's crontab (`crontab -e`). `-n` only sends mail when it fails, and `-s` stops two runs overlapping:

   ```
   15 3 * * * -ns /var/castlebarac/current/bin/backup
   ```

## Restoring

`bin/restore-backup` downloads a backup, decrypts it, unpacks it into an empty folder and checks the database. It reads the same settings as `bin/backup`, so on a laptop set them as environment variables (only the `BUNNY_` ones are needed), or point `BACKUP_ENV_FILE` at a file.

```sh
bin/restore-backup --list
bin/restore-backup --key path/to/backup.key                     # the newest daily backup
bin/restore-backup --key path/to/backup.key --into tmp/restored weekly/castlebarac-20261227T0315.tar.gz.age
```

The folder it unpacks into has `REVISION` and a `storage/` folder with `production.sqlite3` and the uploads.

### Trying a backup in development

Do this every few months, so a lost key or a broken backup turns up before it's needed:

1. `bin/restore-backup --key … --into tmp/restored`
2. Move `storage/` aside, put `tmp/restored/storage` in its place, and rename `production.sqlite3` to `development.sqlite3`.
3. `bin/rails db:migrate`, start the app, and check that posts, people and images look right.
4. Put the old `storage/` back.

### Restoring production

1. Unpack the backup on the server: `bin/restore-backup --key … --into /var/castlebarac/shared/restored`. Copy the key there only for this, and delete it afterwards.
2. `doas rcctl stop castlebarac`
3. Move `/var/castlebarac/shared/storage` aside as `storage.broken`. Don't delete it.
4. Move `restored/storage` to `/var/castlebarac/shared/storage`, and move `production_queue.sqlite3` back into it from `storage.broken`.
5. Make sure the files belong to the app's user and have mode 600.
6. From `/var/castlebarac/current`, run `RAILS_ENV=production bin/rails db:migrate:status`. If the backup is from before the release's migrations, run `RAILS_ENV=production bin/rails db:migrate`.
7. `doas rcctl start castlebarac`, check the site, then delete `storage.broken` once you're sure.

# Back up a local database and prove it can be restored

This exercise covers the standard local PostgreSQL 19 setup in `zi-app-db`. For the Ubuntu server use the [staging procedure](https://github.com/povverster/zi-app-deploy/blob/main/docs/06-backup-and-restore.md). These two archive formats have different procedures.

Use **Git Bash** on Windows, or Bash on Linux. A binary dump needs a binary-safe redirect. Stay in the same terminal. Run each block separately. If any command reports an error, stop. Keep the backup on protected storage outside Git. Only restore an archive you trust.

## 1. Identify the source

Start the local database using the [README](../README.md#start-local-postgresql). Close the API and other writers for the exercise. In the `zi-app-db` folder run the following commands.

```bash
docker context show
docker compose ps
docker compose exec -T postgres psql -X -U zi_app -d zi_app -c 'SELECT current_database(), version()'
docker compose exec -T postgres psql -X -U zi_app -d zi_app -c 'SELECT count(*) FROM "__EFMigrationsHistory"'
```

Check the local engine, database `zi_app`, version 19 and the number of applied migrations. Record the count. If your credentials or database name differ, adjust the source commands. If the schema is missing, check the mounted volume and database first.

## 2. Create a private copy

```bash
umask 077
mkdir -p "$HOME/zi-local-backups"
folder=$(mktemp -d "$HOME/zi-local-backups/zi-XXXXXXXX") || exit 1
docker compose exec -T postgres pg_dump -U zi_app -Fc --no-privileges zi_app > "$folder/database.partial" &&
  test -s "$folder/database.partial" &&
  mv "$folder/database.partial" "$folder/database.dump" &&
  (cd "$folder" && sha256sum database.dump > SHA256SUMS) &&
  printf 'Archive folder: %s\n' "$folder"
```

Expect an archive folder name. Keep both files. A `.partial` file means the dump did not finish. The archive includes application data and accounts. It omits cluster roles, your local settings and machine keys. It is **not encrypted**. Keep a separate encrypted copy and protect the directory using Windows permissions when on Windows.

## 3. Restore into an isolated container

The following commands create a temporary PostgreSQL server with no host ports or attached development volume. Its random password is only for this disposable instance. Do not reuse the name of an existing container. The ID comes directly from `docker run`.

```bash
(cd "$folder" && sha256sum -c SHA256SUMS) || exit 1
trial=$(docker run -d --rm --network none -e POSTGRES_USER=zi_app -e POSTGRES_DB=zi_app \
  -e POSTGRES_PASSWORD="$(openssl rand -hex 24)" postgres:19.0) || exit 1
echo "$trial"
docker exec "$trial" pg_isready -h 127.0.0.1 -U zi_app -d zi_app
```

Repeat **only the last line** until it says `accepting connections`. Then run the following commands.

```bash
docker exec -i "$trial" pg_restore -U zi_app -d zi_app --no-owner --no-privileges \
  --exit-on-error --single-transaction < "$folder/database.dump"
docker exec "$trial" psql -X -U zi_app -d zi_app -c 'SELECT count(*) FROM "__EFMigrationsHistory"'
docker exec "$trial" psql -X -U zi_app -d zi_app -c 'SELECT count(*) FROM portfolios'
```

The migration count must match step 1. Compare a known table count with the original as well. A checksum detects accidental changes. It cannot prove who created an archive. [PostgreSQL restore considerations](https://www.postgresql.org/docs/19/app-pgrestore.html) apply even to local files.

## 4. Finish the exercise

```bash
docker stop "$trial"
unset trial
docker compose ps
```

The temporary server removes itself and its anonymous volume. The original remains available. If recovery is actually needed, preserve the original. Have the owner approve a separate new volume, restore into it and verify before switching `POSTGRES_VOLUME`. See the [upgrade guide](04-postgresql-upgrade.md) for how a volume switch works. Never use the exercise container as the new permanent database.

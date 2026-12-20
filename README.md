# ZiApp local PostgreSQL

[![CI](https://github.com/povverster/zi-app-db/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/povverster/zi-app-db/actions/workflows/ci.yml)

Run a local PostgreSQL instance for ZiApp. Start with a blank volume and fictional trades. [Practice restoring a backup](docs/01-backup-and-restore.md) in isolation before relying on it.

**Public repository.** Use synthetic data for examples, tests and screenshots. See [how to keep your data private](https://github.com/povverster/zi-app-deploy/blob/main/docs/08-public-repositories.md) before pushing changes.

The [API](https://github.com/povverster/zi-app-api) owns EF Core migrations. The [web app](https://github.com/povverster/zi-app-web) talks to that API. The [deployment repository](https://github.com/povverster/zi-app-deploy) runs a separate database on the staging VM. A change here never deploys to a server.

## Before you begin

Install Git and Docker Desktop using Linux containers. Start Docker Desktop and wait until the engine is running. Use a new PowerShell terminal in the folder containing your repositories. Skip any clone you already have.

```powershell
git clone https://github.com/povverster/zi-app-db.git
git clone https://github.com/povverster/zi-app-api.git
git clone https://github.com/povverster/zi-app-web.git
Set-Location zi-app-db
docker version
docker compose version
```

Expect a Docker **Server** version and the Compose plugin version. An error connecting to Docker means you should wait for Docker Desktop or check your Docker context. Use the local engine.

## Moving an existing checkout

**Already have a database?** Preserve the ignored `.env` from the former `zi-app-infra` folder. Move it into `zi-app-db` once, only if the destination is absent. Never overwrite a working file. If it is already here, leave it in place. The original Compose project `zi-app` and service `postgres` still identify the same database. The new filename is `docker-compose.yml`.

```powershell
docker ps -a --filter label=com.docker.compose.project=zi-app --format 'table {{.Names}}\t{{.Image}}\t{{.Mounts}}'
docker volume ls --format '{{.Name}}' | Select-String '^zi-app_'
if (Test-Path .env) { Select-String -Path .env -Pattern '^POSTGRES_VOLUME=' }
```

The default volume is `zi-app_postgres_data`. A previous upgrade may have selected `zi-app_postgres_data_19` using `POSTGRES_VOLUME`. Keep that selection even if both exist. If the old container is present, inspect its mount with `docker inspect --format '{{range .Mounts}}{{.Name}} {{.Destination}}{{end}}' CONTAINER_NAME`, replacing the final word with its actual name. If unsure, stop and identify the correct volume first. Follow the [18 to 19 upgrade guide](docs/04-postgresql-upgrade.md) before opening a version 18 volume with PostgreSQL 19. A new empty database can also mean that you selected the wrong volume.

## Start local PostgreSQL

For a new installation or a confirmed PostgreSQL 19 volume, run from `zi-app-db`. Stop on an error.

```powershell
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
git check-ignore .env
docker compose config --quiet
docker compose up -d --wait postgres
docker compose ps
docker compose exec -T postgres psql -X -U zi_app -d zi_app -c 'SELECT current_database(), current_user, version()'
```

Expect `.env` to be ignored, a healthy container and PostgreSQL 19. The first start downloads an image. Applying this Compose file may replace an existing container to bind port 5432 to `127.0.0.1`. It reuses the selected volume. Stop local writers and back up valuable data before a change. If you customized the database or user, substitute them in the commands. The example password is for local use only.

## Create or update the application tables

1. Install the SDK specified in the [API setup](https://github.com/povverster/zi-app-api#local-development). Stop a running local API. Back up existing work before an upgrade.
2. Verify the API points to the local database. EF uses `ConnectionStrings__Database` if set, otherwise the local defaults. If you changed the port or credentials, follow the API instructions to match both the tool and the running app. Keep secrets outside Git.
3. With the default local settings, use the following commands. If the first check warns about an override, stop and verify its destination privately.

```powershell
Set-Location ../zi-app-api
if ($env:ConnectionStrings__Database) { throw 'Verify the database override before continuing' }
dotnet tool restore
dotnet restore ZiApp.sln --locked-mode
dotnet ef database update --project src/ZiApp.Infrastructure --startup-project src/ZiApp.Api
dotnet ef migrations list --project src/ZiApp.Infrastructure --startup-project src/ZiApp.Api
```

Expect no pending migrations. Running Compose alone creates the server and database. EF creates the application tables. Read the [schema and feature notes](docs/02-schema-and-app.md) for upgrade details.

4. Follow the [first administrator guide](https://github.com/povverster/zi-app-api/blob/main/docs/security/authentication.md). Start the API with `dotnet run --project src/ZiApp.Api --launch-profile http`. Open [health](http://localhost:5050/health) and expect `Healthy`.
5. In a second terminal in `zi-app-web`, follow the [web setup](https://github.com/povverster/zi-app-web#start-locally), run `npm ci` and `npm run dev`. Open [the local site](http://localhost:5173). Sign in with your own development account.

## Inspect in DBeaver

Choose **New Database Connection → PostgreSQL**. Use host `127.0.0.1`, port `5432`, database and username `zi_app` and the password in your private `.env`. Select **Test Connection → Finish**. Open **Schemas → public → Tables** and refresh. In a SQL editor for this connection run the following read-only query.

```sql
SELECT "MigrationId", "ProductVersion"
FROM public."__EFMigrationsHistory"
ORDER BY "MigrationId";
```

Compare the rows with the migration list in the API. If only older entries appear, check your host, port and database before applying pending migrations. Never add or delete history rows by hand.

## Stop, restart or troubleshoot

Return to `zi-app-db`. Use `docker compose stop postgres` to pause, `docker compose up -d --wait postgres` to resume and `docker compose logs --tail 40 postgres` to inspect startup locally. Keep logs private. **Never use `down -v` or prune volumes on your development database.**

| Symptom | First check |
| --- | --- |
| Port already allocated | Check `docker ps` and other PostgreSQL installations. Choose a free `POSTGRES_PORT` and update the API, EF and DBeaver together. |
| Password rejected | Match the credentials used when the volume was created. Changing `.env` alone does not rotate a database password. |
| Incompatible data directory | Stop and follow the major upgrade guide. Preserve the old volume. |
| Tables or accounts look missing | Verify the selected volume, migration history and database before writing anything. |

## Test a change to this repository

With Docker running, Python 3 and Bash available, open Git Bash here and run `bash scripts/check.sh`. It creates a separate project, writes a test row, replaces the container, reads the same row and cleans up the test volumes. Expect `PostgreSQL retained the test row after container replacement.` GitHub runs this as **Local database CI → validate**. See [the PR tutorial](https://github.com/povverster/zi-app-deploy/blob/main/docs/01-team-workflow.md) and [the CI/CD installation guide](https://github.com/povverster/zi-app-deploy/blob/main/docs/02-ci-cd-setup-step-by-step.md).

For local backups use [the local backup drill](docs/01-backup-and-restore.md). For the VM use [staging recovery](https://github.com/povverster/zi-app-deploy/blob/main/docs/06-backup-and-restore.md). Keep dumps and private files outside all checkouts.

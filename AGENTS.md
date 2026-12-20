# ZiApp local database

## Public repository handoff, 2026-12-20

- Keep local data, report downloads and recovery archives outside Git. The Compose project, port and volume selection are unchanged.
- The disposable persistence check passed after container replacement. Never point it at the developer volume.
- Use fictional examples throughout. Keep private data, derived figures, machine paths and file hashes out of Git, PRs, logs and screenshots. Never add private records to a blocklist.
- Check the staged diff and run `python -B scripts/check_public_files.py` before pushing. The check covers common file paths only. Review JSON, text and images manually.
- Use GitHub noreply attribution. The shared history was rewritten for privacy. Keep older clones offline and start from the current main branch. [Contributor instructions](https://github.com/povverster/zi-app-deploy/blob/main/docs/08-public-repositories.md).
- Staging remains off pending VM setup and release verification. Preserve public visibility and protected main rules.

## Scope and handoff

This Git repository owns the **local** PostgreSQL service. It was separated from deployment on 2026-12-12. Keep it alongside zi-app-api, zi-app-web and zi-app-deploy. It does not publish images, contain customer data or request staging. The [API](https://github.com/povverster/zi-app-api/blob/main/AGENTS.md) owns EF migrations and authentication. [Deployment](https://github.com/povverster/zi-app-deploy/blob/main/AGENTS.md) owns server configuration and recovery.

- Read [setup](README.md) and the [isolated restore drill](docs/01-backup-and-restore.md) and inspect Git status first. Use a branch named `<type>/pvr-YYYYMMDD-<description>` from up-to-date main. Commit or push only on request. Keep LF endings. Update README, this guide and the Unreleased changelog together.
- Keep the Compose project name `zi-app`, service `postgres`, database `zi_app` and default port 5432. An existing setup may select a different volume via the ignored .env file. Always inspect the actual target. Never print resolved credentials or commit dumps, reports, keys or .env.
- Preserve the existing .env and volume across checkout moves. Never reset or prune a user volume without explicit authorization. Use the [major upgrade procedure](docs/04-postgresql-upgrade.md) for existing 18.x clusters. Keep migrations in zi-app-api. Do not change historical migrations when updating PostgreSQL.
- Run `docker compose --env-file .env.example config --quiet` then `bash scripts/check.sh` with Docker running and Python 3 installed. CI runs the same isolated persistence check. The local DB is independent of the staging release. Align server and fixture versions via the [maintenance guide](https://github.com/povverster/zi-app-deploy/blob/main/docs/05-dependency-updates.md).
- After publication, verify Local database CI on GitHub, protect main and select the validate check. Never add deployment credentials here.

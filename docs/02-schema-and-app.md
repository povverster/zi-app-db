# How database changes relate to ZiApp features

Use the [local setup](../README.md) first. This reference explains existing migrations and the data to preserve. Apply pending migrations in order from the current API checkout.

## Database migrations

Start PostgreSQL from the repository root, then apply migrations from the sibling API repository using
its [migration instructions](https://github.com/povverster/zi-app-api/blob/main/README.md#apply-pending-migrations).
API startup does not apply them automatically.

The manual-trade stage requires `AddManualTradeEntry` after the existing identity
migration. It preserves existing data. Do not delete tables or the Docker volume.
See the [trade guide](https://github.com/povverster/zi-app-api/blob/main/docs/trading/manual-trade-entry.md#exchange-rate-handoff-and-migrations)
for the new pending-rate/correction schema and downgrade restrictions. Successful
API integration tests use separate disposable databases, not your local database.

NBU rate resolution additionally requires `20260920191527_AddNbuExchangeRates`
after `AddManualTradeEntry`. This preserves existing rates/trades and adds
provenance and resolution audit fields. Downgrade refuses to erase that new history.
Use the same migration procedure, without resetting the database.

The API needs outbound HTTPS to `bank.gov.ua` for on-demand rate requests, with
no API key. There is no rate scheduler or automatic backfill to configure.
See the [NBU guide](https://github.com/povverster/zi-app-api/blob/main/docs/exchange-rates/nbu-exchange-rates.md)
for exact-date behavior, errors, and acceptance checks. Automated tests use fixed
NBU responses. Existing Compose services and volumes are unchanged.

## Split/holdings upgrade

The API additionally requires `20261002125349_AddSplitManagement` after
`AddNbuExchangeRates`. It preserves existing splits/trades/rates/reports and adds
split ordering/provenance/correction storage. Downgrade refuses to erase new
split history. Use forward migrations without deleting the database.

Drain older API writers before upgrading: this stage coordinates trade and split
changes with a shared/exclusive ledger lock that older writers do not take.
Apply the migration to the confirmed target, then run only updated writers.
Use the [split/holdings acceptance guide](https://github.com/povverster/zi-app-api/blob/main/docs/holdings/splits-and-holdings.md).
No Compose/volume changes or extra network configuration are needed. Holdings
GET does not fetch rates. Passing integration tests does not migrate your local DB.

## Saved draft report upgrade

The later [2025 filing-readiness research](https://github.com/povverster/zi-app-api/blob/main/docs/reports/ua-2025-filing-readiness.md)
remains a legal-research baseline, not filing approval. Its separate annual
preparation API is now implemented. See the additional upgrade below. The
existing saved-report upgrade instructions remain unchanged.

The API requires `20261002140835_AddDraftTaxReports` after `AddSplitManagement`.
It preserves source data and existing runs, adds nullable report snapshot metadata
and widens calculated match columns to retain full .NET decimal precision.
Legacy runs are not backfilled with guessed historical inputs. Downgrade refuses
to erase saved snapshots or narrow calculated values with precision/range loss.

Stop/drain old API writers, back up the confirmed target database and apply the
forward migration before starting updated instances. Use the
[report acceptance guide](https://github.com/povverster/zi-app-api/blob/main/docs/reports/draft-tax-reports.md) to verify
saved history, exports, missing-rate handling and privacy. Reports are drafts,
not official filings, and never contact NBU during creation or reads.

No Compose/volume changes or extra services are needed. Backups must preserve
private report snapshots together with their source/audit data. Automated tests
use disposable databases and do not migrate the user's development database.

## Annual preparation upgrade

The [annual preparation contract](https://github.com/povverster/zi-app-api/blob/main/docs/reports/annual-preparation-drafts.md)
requires `20261003152645_AddAnnualPreparationDrafts` after `AddDraftTaxReports`.
It adds only a separate owner-scoped snapshot table with its index/constraints.
Previous portfolio reports, trades and values remain unchanged. Downgrade refuses
to erase any saved annual drafts. Use forward migrations without resetting data.

Confirm/back up the target and follow the same controlled migration procedure.
API startup and tests do not migrate the user's database. No new Compose service,
secret, external network dependency or volume is needed. Include annual snapshots,
outside-app amounts and evidence references in private-data backup/logging design.
All annual drafts remain non-filing-ready, with no payable or accepted loss deduction.

## Configured-tax reporting upgrade

The [configured-report API](https://github.com/povverster/zi-app-api/blob/main/docs/reports/configured-tax-reports.md)
needs `20261004144649_AddConfiguredTaxReports` after `AddAnnualPreparationDrafts`.
It adds private yearly settings revisions and configured-report snapshots without
rewriting existing data. Downgrade refuses to erase saved settings/reports.
Follow the same target-confirmation, backup and controlled forward-migration
procedure above. No volume reset, new service or Compose change is required.
Include these private records in backup/restore design. Tests migrated only
disposable databases, not the user's database.

User-configured reporting does not wait for the older specialist-review gate.
Official forms remain separate. Web foundation/authentication are implemented.
The [web tax report guide](https://github.com/povverster/zi-app-web/blob/main/docs/configured-tax-ui.md) covers per-portfolio rates and taxes. The [2025 annual preparation guide](https://github.com/povverster/zi-app-web/blob/main/docs/annual-preparation-ui.md) covers the separate summary across portfolios. Its browser acceptance creates and removes an isolated PostgreSQL instance and uses the existing annual preparation migration.

The API uses .NET 11. Check the SDK against the API repository's `global.json` and use matching 11.0 base images. [API changelog](https://github.com/povverster/zi-app-api/blob/main/CHANGELOG.md)

Performance development starts with the [offline calculation and source assessment](https://github.com/povverster/zi-app-api/blob/main/docs/performance/portfolio-performance.md). The reference example requires neither a database nor market-data credentials. Apply `20261211202733_AddDailyCloses` after `AddConfiguredTaxReports` in the normal backed-up schema window. It creates an empty `daily_closes` table. Include revisions in backups. Downgrade refuses to drop a populated table. The API integration suite verifies upgrades and rollback on disposable PostgreSQL. The next migration, `20261211203520_AddPortfolioCashStatements`, adds owner-private opening cash, coverage and movement history. Back up both cash tables together with portfolios and instruments. Downgrade refuses to erase even a confirmed empty statement. Apply only to a confirmed, backed-up target. Compose needs no additional service or credentials.

The [daily valuation API](https://github.com/povverster/zi-app-api/blob/main/docs/performance/portfolio-performance.md#daily-valuation-api) uses the same migrations. The API image already installs tzdata for exchange close times. Run `dotnet test ZiApp.sln -c Release --filter FullyQualifiedName~Performance` from `zi-app-api` with Docker running. The integration cases seed synthetic data in disposable PostgreSQL. A local database without closing observations will show price or benchmark gaps.

Run `npm run test:api:real` in the sibling web checkout with Docker for the [performance UI example](https://github.com/povverster/zi-app-web/blob/main/docs/performance-ui.md). The harness seeds prices and index levels only in a disposable database and removes it after verification. No additional services, migrations or provider credentials are required for this UI change.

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
`AddNbuExchangeRates`. It preserves existing splits/trades/rates and adds
split ordering/provenance/correction storage. Downgrade refuses to erase new
split history. Use forward migrations without deleting the database.

Drain older API writers before upgrading: this stage coordinates trade and split
changes with a shared/exclusive ledger lock that older writers do not take.
Apply the migration to the confirmed target, then run only updated writers.
Use the [split/holdings acceptance guide](https://github.com/povverster/zi-app-api/blob/main/docs/holdings/splits-and-holdings.md).
No Compose/volume changes or extra network configuration are needed. Holdings
GET does not fetch rates. Passing integration tests does not migrate your local DB.

## Tax rates and the tax report

The [web tax report guide](https://github.com/povverster/zi-app-web/blob/main/docs/tax-report-ui.md) covers the yearly tax rates and the tax report
for one or all portfolios. Only the rates are stored, in `tax_settings_revisions`. The report is calculated from the existing tables and stores
nothing. See the [API contract](https://github.com/povverster/zi-app-api/blob/main/docs/reports/period-tax-report.md).

An earlier version saved reports. The migrations `20261002140835_AddDraftTaxReports`, `20261003152645_AddAnnualPreparationDrafts` and
`20261004144649_AddConfiguredTaxReports` created their tables, and `20270102021442_RemoveSavedTaxReports` deletes them again with everything
saved in them. Trades, portfolios and tax rates stay. A downgrade creates the tables empty, so only a [backup](01-backup-and-restore.md) still
has the old reports.

The API uses .NET 11. Check the SDK against the API repository's `global.json` and use matching 11.0 base images. [API changelog](https://github.com/povverster/zi-app-api/blob/main/CHANGELOG.md)

Performance development starts with the [offline calculation and source assessment](https://github.com/povverster/zi-app-api/blob/main/docs/performance/portfolio-performance.md). The reference example requires neither a database nor market-data credentials. Apply `20261211202733_AddDailyCloses` after `AddConfiguredTaxReports` in the normal backed-up schema window. It creates an empty `daily_closes` table. Include revisions in backups. Downgrade refuses to drop a populated table. The API integration suite verifies upgrades and rollback on disposable PostgreSQL. The next migration, `20261211203520_AddPortfolioCashStatements`, adds owner-private opening cash, coverage and movement history. Back up both cash tables together with portfolios and instruments. Downgrade refuses to erase even a confirmed empty statement. Apply only to a confirmed, backed-up target. Compose needs no additional service or credentials.

The [daily valuation API](https://github.com/povverster/zi-app-api/blob/main/docs/performance/portfolio-performance.md#daily-valuation-api) uses the same migrations. The API image already installs tzdata for exchange close times. Run `dotnet test ZiApp.sln -c Release --filter FullyQualifiedName~Performance` from `zi-app-api` with Docker running. The integration cases seed synthetic data in disposable PostgreSQL. A local database without closing observations will show price or benchmark gaps.

Run `npm run test:api:real` in the sibling web checkout with Docker for the [performance UI example](https://github.com/povverster/zi-app-web/blob/main/docs/performance-ui.md). The harness seeds prices and index levels only in a disposable database and removes it after verification. No additional services, migrations or provider credentials are required for this UI change.

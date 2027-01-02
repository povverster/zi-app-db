# Changelog

## [Unreleased]

### Changed

- The [database guide](docs/02-schema-and-app.md) describes the new table with closing prices, which replaces the empty table `daily_closes`. Nothing to do in this repository.
- The [database guide](docs/02-schema-and-app.md#tax-rates-and-the-tax-report) describes the new migration that deletes the old saved reports. Yearly tax rates stay.
- The README explains migrations in one short block, with examples of when to run them and what you should see.
- The PostgreSQL 18 to 19 upgrade guide and example settings now use `zi-app_db` for the new volume, without a version suffix. The default volume is unchanged. Existing installations keep their `POSTGRES_VOLUME` selection.

### Security

- Keep local data, report downloads and recovery archives outside Git. The Compose project, port and volume selection are unchanged.
- Added ignore rules and a CI check for common private files. Contributor guidance covers safe examples and fresh clones after the public history cleanup.

### Added

- Local PostgreSQL 19.0 configuration, independent CI persistence check, Dependabot and developer guides. Existing installations keep their Compose project name and volume selection. New container bindings are loopback only.
- Added a local backup and isolated restore tutorial, API migration checks and a guide for moving existing checkouts.

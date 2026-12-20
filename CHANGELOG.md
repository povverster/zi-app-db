# Changelog

## [Unreleased]

### Security

- Keep local data, report downloads and recovery archives outside Git. The Compose project, port and volume selection are unchanged.
- Added ignore rules and a CI check for common private files. Contributor guidance covers safe examples and fresh clones after the public history cleanup.

### Added

- Local PostgreSQL 19.0 configuration, independent CI persistence check, Dependabot and developer guides. Existing installations keep their Compose project name and volume selection. New container bindings are loopback only.
- Added a local backup and isolated restore tutorial, API migration checks and a guide for moving existing checkouts.

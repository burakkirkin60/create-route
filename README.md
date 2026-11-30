# Create Route

## Technology stack

- Mobile app: Flutter with Dart
- Backend: NestJS with TypeScript
- Database: MySQL

## Branch structure

- `main`: release-ready code
- `develop`: shared base for upcoming work and integration
- `dev1` through `dev5`: assigned developer branches based on `develop`

All five developers have the same general developer role. Each developer uses their assigned `devN` branch for all work. GitHub `Write` access technically allows pushing to any unprotected branch, so coordinate before changing another developer's branch.

## Pull request and merge flow

`devN` → `develop` → `main`

Push changes to your assigned `devN` branch, then open a pull request to `develop`. For a release, open a pull request from `develop` to `main`. Do not create `feature/*` branches or push directly to `develop` or `main`.

Each pull request requires at least one approval from a developer other than its author. The latest push must also receive approval from someone other than its author. Resolve review conversations before merging. Run relevant tests and checks, and report the results in the pull request.

The active GitHub ruleset protects `main` and `develop`, requires pull requests and independent approval, and blocks force pushes and branch deletion. See [CONTRIBUTING.md](CONTRIBUTING.md) for the full review, protection, and merge rules.

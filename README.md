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

The flow is `devN` → `develop` → `main`. Push updates directly to your assigned `devN` branch, then open a pull request to `develop`; use a pull request from `develop` to `main` for a release. Do not create `feature/*` branches. Each pull request requires at least one approval from a developer other than its author, approval of the latest reviewable push by someone other than its author, resolved review conversations, and the available test/build checks. Do not push directly to `develop` or `main`.

The active GitHub ruleset protects `main` and `develop`. It requires pull requests, independent approval, and resolved review conversations, and blocks force pushes and branch deletion. See [CONTRIBUTING.md](CONTRIBUTING.md) for the full review, protection, and merge rules.

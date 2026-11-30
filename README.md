# Create Route

## Technology stack

- Mobile app: Flutter with Dart
- Backend: NestJS with TypeScript
- Database: MySQL

## Branch structure

- `main`: release-ready code
- `develop`: shared base for upcoming work and integration
- `dev1` through `dev5`: current developer branches for base-code work
- `feature/dev1` through `feature/dev5`, `feature/integration`, and `feature/testing`: reserved for future feature work; they are not required for the current base-code setup

All five developers have the same general developer role. Each developer should use their assigned `devN` branch for base code. GitHub `Write` access technically allows pushing to any unprotected branch, so coordinate before changing another developer's branch.

## Pull request and merge flow

`devN` → `develop` → `main`

Developers can push base code directly to their assigned `dev1`–`dev5` branch. Open a pull request to merge changes into `develop`, then use a pull request from `develop` to `main` for a release. Each pull request requires at least one approval from a developer other than its author, approval of the latest reviewable push by someone other than its author, resolved review conversations, and the available test/build checks. Do not push directly to `develop` or `main`.

An active GitHub ruleset protects `main`, `develop`, `feature/integration`, and `feature/testing`. It blocks force pushes and branch deletion. Feature branches are not needed for current base-code work. See [CONTRIBUTING.md](CONTRIBUTING.md) for the full review, protection, and merge rules.

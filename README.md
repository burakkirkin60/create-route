# Create Route

## Branch structure

- `main`: release-ready code
- `develop`: shared base for upcoming work and integration
- `dev1` through `dev5`: developer branches created from `develop`
- `feature/dev1` through `feature/dev5`: developer-specific update branches
- `feature/integration`: combines developer changes
- `feature/testing`: tests the combined candidate

All five developers have the same general developer role. Each developer uses the matching `feature/devN` branch for their changes. Direct pushes are limited to the assigned developer branch.

## Pull request and merge flow

`feature/devN` → `feature/integration` → `feature/testing` → `develop` → `main`

Pull requests are required for the shared integration, testing, development, and release branches. Each pull request requires at least one approval from a developer other than its author, approval of the latest reviewable push by someone other than its author, resolved review conversations, and the available test/build checks. Do not push directly to `main` or `develop`.

An active GitHub ruleset protects `main`, `develop`, `feature/integration`, and `feature/testing`. It blocks force pushes and branch deletion. See [CONTRIBUTING.md](CONTRIBUTING.md) for the full review, protection, and merge rules.

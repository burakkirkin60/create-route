# Create Route

## Branch structure

- `main`: release-ready code
- `develop`: shared base for upcoming work and integration
- `dev1` through `dev5`: developer branches created from `develop`
- `feature/dev1` through `feature/dev5`: developer-specific update branches
- `feature/integration`: combines developer changes
- `feature/testing`: tests the combined candidate

All five developers have the same general developer role. Each developer may use the matching `devN` branch and `feature/devN` branch for their work.

The pull request flow for feature updates is:

`feature/devN` → `feature/integration` → `feature/testing` → `develop` → `main`

Developers need GitHub `Write` permission to push branches and open pull requests. A pending invitation becomes active only after the invitee accepts it.

See [CONTRIBUTING.md](CONTRIBUTING.md) for branch rules and pull request requirements.

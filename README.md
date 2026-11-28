# Create Route

## Branch structure

- `main`: release-ready code
- `develop`: shared base for upcoming work
- `feature/dev1` through `feature/dev5`: developer-specific update branches
- `feature/integration`: combines developer changes
- `feature/testing`: tests the combined candidate

The pull request flow is:

`feature/devN` → `feature/integration` → `feature/testing` → `develop` → `main`

See [CONTRIBUTING.md](CONTRIBUTING.md) for developer roles, branch rules, and pull request requirements.

# Create Route

## Branch structure

- `main`: release-ready code
- `develop`: shared base for upcoming work
- `feature/dev1` through `feature/dev5`: developer-specific update branches
- `feature/integration`: combines developer changes
- `feature/testing`: tests the combined candidate

Dev1 through Dev5 all have the general developer role and use their assigned `feature/devN` branch.

The pull request flow is:

`feature/devN` → `feature/integration` → `feature/testing` → `develop` → `main`

Each developer needs GitHub `Write` permission to push to their feature branch and open pull requests. Pending invitations must be accepted before access becomes active.

See [CONTRIBUTING.md](CONTRIBUTING.md) for branch rules and pull request requirements.

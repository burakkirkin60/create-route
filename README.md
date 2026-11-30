# Create Route

## Branch structure

- `main`: release-ready code
- `develop`: shared base for upcoming work and integration
- `dev1` through `dev5`: developer branches created from `develop`
- `feature/dev1` through `feature/dev5`: developer-specific update branches
- `feature/integration`: optional branch for combining developer changes
- `feature/testing`: optional branch for testing a combined candidate

All five developers have the same general developer role. Each developer may use the matching `devN` and `feature/devN` branches to organize their work.

## Push, pull, and pull requests

Collaborators with GitHub `Write` permission can pull and push to any unprotected branch. The repository currently has no branch protection or rulesets, so direct pushes are allowed, including to `main` and `develop`.

Pull requests are optional, and reviewer approval is not required. Available tests and checks are recommended before sharing changes. See [CONTRIBUTING.md](CONTRIBUTING.md) for branch names and collaboration guidance.

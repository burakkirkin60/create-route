# Contributing

## Branch model

- `main` contains release-ready code.
- `develop` is the integration and merge branch for the next release.
- Each developer has a persistent work branch: `feature/dev1`, `feature/dev2`, `feature/dev3`, `feature/dev4`, or `feature/dev5`.
- Dev5 is the project owner and uses `feature/dev5`.
- Create all developer branches from `develop`. Each developer should commit to their assigned branch.
- Merge developer branches into `develop` through pull requests. Merge `develop` into `main` through a release pull request.

## Branch naming

Use lowercase names:

- `feature/dev1` through `feature/dev5` for each developer's persistent work branch
- `bugfix/<issue-id>-<short-description>` for an isolated bug fix
- `chore/<short-description>` for maintenance

Examples:

- `feature/dev3`
- `bugfix/scrum-124-empty-route`
- `chore/update-dependencies`

Keep temporary branch names short and descriptive. Do not include personal names.

## Pull request workflow

1. Update your local `develop` branch.
2. Work on your assigned `feature/devN` branch and keep it current by merging `develop` into it before starting new work.
3. Make focused commits and push your assigned branch.
4. Open a pull request from `feature/devN` to `develop`. Link the related issue and describe the change and how it was checked.
5. Request at least one approval from a team member who did not author the pull request. Resolve review conversations and ensure required checks pass, when configured.
6. Squash and merge the pull request into `develop`. Keep the persistent developer branch for future work; do not delete it.

Do not push directly to `main` or `develop`; use pull requests.

## Releasing

When `develop` is ready for release, open a pull request from `develop` to `main`. Apply the same review and check requirements. Use a merge commit so the release integration point remains visible in the history.

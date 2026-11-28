# Contributing

## Branch model

- `main` contains release-ready code.
- `develop` is the integration branch for the next release.
- Short-lived work branches start from `develop` and are merged back into `develop` through a pull request.

## Branch naming

Use lowercase names with hyphens:

- `feature/<issue-id>-<short-description>` for new functionality
- `bugfix/<issue-id>-<short-description>` for bug fixes
- `chore/<short-description>` for maintenance

Examples:

- `feature/scrum-123-route-search`
- `bugfix/scrum-124-empty-route`
- `chore/update-dependencies`

Keep branch names short and descriptive. Do not include personal names.

## Pull request workflow

1. Update your local `develop` branch.
2. Create a work branch from `develop`.
3. Make focused commits and push the work branch.
4. Open a pull request targeting `develop`. Link the related issue and describe the change and how it was checked.
5. Request at least one approval from a team member who did not author the pull request. Resolve review conversations and ensure required checks pass, when configured.
6. Squash and merge the pull request into `develop`, then delete the work branch.

Do not push directly to `main` or `develop`; use pull requests.

## Releasing

When `develop` is ready for release, open a pull request from `develop` to `main`. Apply the same review and check requirements. Use a merge commit so the release integration point remains visible in the history.

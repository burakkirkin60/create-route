# Contributing

## Branch model

- `main` contains release-ready code.
- `develop` is the integration branch for the next release.
- Each developer has a persistent work branch: `feature/dev1`, `feature/dev2`, `feature/dev3`, `feature/dev4`, or `feature/dev5`.
- `feature/integration` is the shared branch for combining developer work.
- `feature/testing` is the shared branch for testing the combined candidate before it reaches `develop`.
- Create all work and shared branches from `develop`. Each developer should commit to their assigned branch.

## Developer roles and branch ownership

| Developer | Role | Assigned branch |
| --- | --- | --- |
| Dev1 | Feature developer | `feature/dev1` |
| Dev2 | Feature developer | `feature/dev2` |
| Dev3 | Feature developer | `feature/dev3` |
| Dev4 | Feature developer | `feature/dev4` |
| Dev5 | Project owner and feature developer | `feature/dev5` |

## Branch naming

Use lowercase names:

- `feature/dev1` through `feature/dev5` for each developer's persistent work branch
- `feature/integration` for combining developer work
- `feature/testing` for testing the combined candidate
- `bugfix/<issue-id>-<short-description>` for an isolated bug fix
- `chore/<short-description>` for maintenance

Examples:

- `feature/dev3`
- `feature/integration`
- `feature/testing`
- `bugfix/scrum-124-empty-route`
- `chore/update-dependencies`

Keep temporary branch names short and descriptive. Do not include personal names.

## Pull request workflow

1. Update your local `develop` branch and keep your assigned `feature/devN` branch current by merging `develop` into it before starting new work.
2. Make focused commits and push your assigned developer branch.
3. Open a pull request from `feature/devN` to `feature/integration` to combine the team's changes. Link the related issue and describe the change.
4. When the combined changes are ready, open a pull request from `feature/integration` to `feature/testing`. Run the available automated and manual checks on this branch.
5. After the combined candidate passes testing, open a pull request from `feature/testing` to `develop`.
6. Request at least one approval from a team member who did not author each pull request. Resolve review conversations and ensure required checks pass, when configured.
7. Use squash and merge for developer pull requests. Keep the persistent developer and shared branches for future work; do not delete them. Sync shared branches from `develop` after each accepted candidate.

Do not push directly to `main` or `develop`; use pull requests.

## Releasing

When `develop` is ready for release, open a pull request from `develop` to `main`. Apply the same review and check requirements. Use a merge commit so the release integration point remains visible in the history.

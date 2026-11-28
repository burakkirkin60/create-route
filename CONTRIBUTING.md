# Contributing

## Primary branches

- `main` contains release-ready code.
- `develop` is the shared base branch for upcoming work and integration.

## Developer branches and roles

Git branches are refs, not folders. The `dev1` through `dev5` branches are separate branches created from `develop`.

All five developers have the same general developer role. Each developer has a matching pair of branches:

| Developer | Role | Developer branch | Update branch |
| --- | --- | --- | --- |
| Dev1 | General developer | `dev1` | `feature/dev1` |
| Dev2 | General developer | `dev2` | `feature/dev2` |
| Dev3 | General developer | `dev3` | `feature/dev3` |
| Dev4 | General developer | `dev4` | `feature/dev4` |
| Dev5 | General developer | `dev5` | `feature/dev5` |

Use the matching `feature/devN` branch for developer updates. Keep developer branches based on and synchronized with `develop`.

## Repository permissions

- Developers need GitHub `Write` permission to push branches and open pull requests.
- The repository owner keeps `Admin` access for repository settings.
- Pending invitations do not grant active access. Each invitee must accept the invitation first.

## Shared feature branches

- `feature/integration` combines work from `feature/dev1` through `feature/dev5`.
- `feature/testing` is used to test the combined candidate before it reaches `develop`.

Both shared branches are based on `develop`.

## Pull request workflow

1. Sync your developer and update branches with `develop` before starting new work.
2. Commit and push updates to your assigned `feature/devN` branch.
3. Open a pull request from `feature/devN` to `feature/integration`. Link the related issue and describe the change.
4. When the combined changes are ready, open a pull request from `feature/integration` to `feature/testing`. Run available automated and manual checks.
5. After the candidate passes testing, open a pull request from `feature/testing` to `develop`.
6. Request at least one approval from a team member who did not author each pull request. Resolve review conversations and ensure required checks pass when configured.
7. Keep the developer and shared branches for future work. Sync them from `develop` after each accepted candidate.

Do not push directly to `main` or `develop`; use pull requests.

## Releasing

When `develop` is ready for release, open a pull request from `develop` to `main`. Apply the same review and check requirements. Use a merge commit so the release integration point remains visible in the history.

## Branch naming

Use lowercase names:

- `dev1` through `dev5` for developer branches
- `feature/dev1` through `feature/dev5` for developer updates
- `feature/integration` for combined work
- `feature/testing` for the test candidate
- `bugfix/<issue-id>-<short-description>` for isolated bug fixes
- `chore/<short-description>` for maintenance

Keep temporary branch names short and descriptive. Do not include personal names.

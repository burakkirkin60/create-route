# Contributing

## Primary branches

- `main` contains release-ready code.
- `develop` is the shared base branch for upcoming work and releases.

GitHub branches are refs, not folders. A branch named `develop` cannot have branches named `develop/dev1` beneath it. Developer branches are created from `develop` and use the `feature/devN` names below.

## Developer roles and branches

All five developers have the same general developer role. Each uses the assigned branch:

| Developer | Role | Assigned branch |
| --- | --- | --- |
| Dev1 | General developer | `feature/dev1` |
| Dev2 | General developer | `feature/dev2` |
| Dev3 | General developer | `feature/dev3` |
| Dev4 | General developer | `feature/dev4` |
| Dev5 | Combining developer | `feature/dev5` |

Use the assigned `feature/devN` branch for that developer's new updates. Create all developer branches from `develop`.

For work shared by multiple developers or not assigned to one developer, create a descriptive `feature/<short-description>` branch from `develop`. For example, shared repository setup may use `feature/project-structure`.

## Repository permissions

- Developers need the GitHub `Write` permission to push to their feature branches and open pull requests.
- The repository owner keeps `Admin` access for repository settings.
- A pending invitation does not grant active repository access. Each invitee must accept the invitation first.

## Shared feature branches

- `feature/integration` combines work from developer and shared feature branches.
- `feature/testing` is used to test the combined candidate before it reaches `develop`.

These shared branches are also based on `develop`.

## Pull request workflow

1. Update your assigned `feature/devN` branch from `develop` before starting new work. Shared work branches should also start from `develop`.
2. Commit and push updates to the relevant feature branch.
3. Open a pull request from `feature/devN` or `feature/<short-description>` to `feature/integration`. Link the related issue and describe the change.
4. When the combined changes are ready, open a pull request from `feature/integration` to `feature/testing`. Run available automated and manual checks.
5. After the candidate passes testing, open a pull request from `feature/testing` to `develop`.
6. Request at least one approval from a team member who did not author each pull request. Resolve review conversations and ensure required checks pass, when configured.
7. Keep the developer and shared branches for future work. Sync them from `develop` after each accepted candidate.

Do not push directly to `main` or `develop`; use pull requests.

## Releasing

When `develop` is ready for release, open a pull request from `develop` to `main`. Apply the same review and check requirements. Use a merge commit so the release integration point remains visible in the history.

## Branch naming

Use lowercase names:

- `feature/dev1` through `feature/dev5` for developer updates
- `feature/integration` for combined work
- `feature/testing` for the test candidate
- `feature/<short-description>` for shared or unassigned work
- `bugfix/<issue-id>-<short-description>` for isolated bug fixes
- `chore/<short-description>` for maintenance

Keep temporary branch names short and descriptive. Do not include personal names.

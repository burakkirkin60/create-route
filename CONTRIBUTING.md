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

Use the matching `feature/devN` branch for developer updates. Keep developer branches based on and synchronized with `develop`. Push directly only to your assigned `feature/devN` branch.

## Repository permissions

- Developers need GitHub `Write` permission to push branches and open pull requests.
- The repository owner keeps `Admin` access for repository settings.
- Pending invitations do not grant active access. Each invitee must accept the invitation first.

## Shared feature branches

- `feature/integration` combines work from `feature/dev1` through `feature/dev5`.
- `feature/testing` is used to test the combined candidate before it reaches `develop`.
- Both shared branches are based on `develop`; update them from `develop` after a candidate is accepted.

## Pull request requirements

- Use the repository pull request template.
- Use a clear title with a type prefix: `feat:`, `fix:`, `docs:`, `refactor:`, `test:`, or `chore:`.
- Describe the purpose and user-visible impact, link the related issue, and list tests or manual checks performed.
- Keep each pull request focused. Include screenshots for user-interface changes when they help reviewers.
- Request at least one approval from a team member who did not author the pull request.
- Resolve review conversations and address requested changes before merging.
- Run the project's available tests, lint checks, and build. If an automated check is not configured, record the manual verification in the pull request.
- Do not merge with unresolved conflicts or failing required checks.

## Pull request and merge flow

1. Sync your assigned `feature/devN` branch with `develop` before starting new work.
2. Push your changes to `feature/devN` and open a pull request with base `feature/integration`.
3. After review and verification, squash-merge each developer pull request into `feature/integration`.
4. When the combined work is ready, open a pull request from `feature/integration` to `feature/testing`. Merge with a merge commit, then run the full available test suite and manual checks.
5. After the candidate passes testing, open a pull request from `feature/testing` to `develop`. Merge with a merge commit after review and checks.
6. For a release, open a pull request from `develop` to `main`. Merge with a merge commit after review and checks.

Do not push directly to `main` or `develop`; use the pull request flow. Keep the persistent developer and shared branches for future work.

## Review responsibilities

All Dev1–Dev5 developers can review changes. The pull request author must request a reviewer who did not author the change. Reviewers check correctness, readability, test coverage, scope, and risks described in the pull request. The author is responsible for responding to comments and updating the branch.

## Required GitHub branch protection

The active repository ruleset `Protect main, develop, integration, and testing` applies to these branches:

- `main`
- `develop`
- `feature/integration`
- `feature/testing`

The ruleset requires pull requests, at least one approval, approval of the latest reviewable push by someone other than its author, dismissal of stale approvals after new commits, and resolution of review conversations. It blocks force pushes and branch deletion. Developer branches remain available for direct pushes. Automated status checks are not required by the ruleset; run available project checks and record any manual verification in the pull request.

## Branch naming

Use lowercase names:

- `dev1` through `dev5` for developer branches
- `feature/dev1` through `feature/dev5` for developer updates
- `feature/integration` for combined work
- `feature/testing` for the test candidate
- `bugfix/<issue-id>-<short-description>` for isolated bug fixes
- `chore/<short-description>` for maintenance

Keep temporary branch names short and descriptive. Do not include personal names.

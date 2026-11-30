# Contributing

## Primary branches

- `main` contains release-ready code.
- `develop` is the shared base branch for upcoming work and integration.

## Developer branches and roles

Git branches are refs, not folders. The `dev1` through `dev5` branches are separate branches created from `develop`.

All five developers have the same general developer role. Use the assigned `devN` branch for current base-code work:

| Developer | Role | Working branch |
| --- | --- | --- |
| Dev1 | General developer | `dev1` |
| Dev2 | General developer | `dev2` |
| Dev3 | General developer | `dev3` |
| Dev4 | General developer | `dev4` |
| Dev5 | General developer | `dev5` |

Upload base code to your assigned `devN` branch and keep it based on and synchronized with `develop`. Developers with `Write` access can technically push to any unprotected branch; use your assigned branch for normal work and coordinate before changing someone else's branch. Do not push directly to `develop` or `main`.

## Repository permissions

- Developers need GitHub `Write` permission to push branches and open pull requests.
- The repository owner keeps `Admin` access for repository settings.
- Pending invitations do not grant active access. Each invitee must accept the invitation first.

## Feature branches

Feature branches are not required for the current base-code work. The existing `feature/dev1` through `feature/dev5`, `feature/integration`, and `feature/testing` branches are reserved for a later feature integration and testing workflow.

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

1. Sync your assigned `devN` branch with `develop` before starting base-code work.
2. Push base code to your assigned `devN` branch.
3. When your changes are ready to join the shared codebase, open a pull request from `devN` to `develop`.
4. After review and verification, merge the pull request into `develop`.
5. For a release, open a pull request from `develop` to `main` and merge after review and checks.

Do not push directly to `develop` or `main`; use the pull request flow. Feature integration and testing branches can be used later when the team begins that work.

## Review responsibilities

All Dev1–Dev5 developers can review changes. The pull request author must request a reviewer who did not author the change. Reviewers check correctness, readability, test coverage, scope, and risks described in the pull request. The author is responsible for responding to comments and updating the branch.

## Required GitHub branch protection

The active repository ruleset `Protect main, develop, integration, and testing` applies to these branches:

- `main`
- `develop`
- `feature/integration`
- `feature/testing`

The ruleset requires pull requests, at least one approval, approval of the latest reviewable push by someone other than its author, dismissal of stale approvals after new commits, and resolution of review conversations. It blocks force pushes and branch deletion. The `dev1` through `dev5` branches remain available for direct base-code pushes. Automated status checks are not required by the ruleset; run available project checks and record any manual verification in the pull request.

## Branch naming

Use lowercase names:

- `dev1` through `dev5` for current developer base-code branches
- `feature/dev1` through `feature/dev5` for future developer feature work
- `feature/integration` for future combined feature work
- `feature/testing` for future feature testing
- `bugfix/<issue-id>-<short-description>` for isolated bug fixes
- `chore/<short-description>` for maintenance

Keep temporary branch names short and descriptive. Do not include personal names.

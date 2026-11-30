# Contributing

## Primary branches

- `main` contains release-ready code.
- `develop` is the shared integration branch and the base for developer branches.

## Developer branches and roles

The `dev1` through `dev5` branches are based on `develop`. All developers have the same general developer role:

| Developer | Role | Assigned branch |
| --- | --- | --- |
| Dev1 | General developer | `dev1` |
| Dev2 | General developer | `dev2` |
| Dev3 | General developer | `dev3` |
| Dev4 | General developer | `dev4` |
| Dev5 | General developer | `dev5` |

Work directly on your assigned `devN` branch. Sync it with `develop` before starting new work. Developers have GitHub `Write` access, which permits pushing to unprotected branches; coordinate with the team and use your assigned branch.

## Pull request workflow

1. Sync your assigned `devN` branch with the latest `develop`.
2. Commit and push your changes to that `devN` branch.
3. Open a pull request from `devN` to `develop`.
4. After `develop` is reviewed and ready for release, open a pull request from `develop` to `main`.

Do not push directly to `main` or `develop`. Use pull requests for both branches.

## Pull request requirements

- Use the repository pull request template.
- Use a clear title with a type prefix: `feat:`, `fix:`, `docs:`, `refactor:`, `test:`, or `chore:`.
- Describe the purpose and user-visible impact, link the related issue, and list tests or manual checks performed.
- Keep each pull request focused. Include screenshots for user-interface changes when they help reviewers.
- Request at least one approval from a team member who did not author the pull request.
- The latest push to the pull request must also be approved by someone other than its author.
- Resolve review conversations and address requested changes before merging.
- Run the available tests, lint checks, and build. If an automated check is not configured, record manual verification in the pull request.
- Do not merge with unresolved conflicts or failing required checks.

## Review responsibilities

All Dev1–Dev5 developers can review changes. The pull request author must request a reviewer who did not author the change. Reviewers check correctness, readability, test coverage, scope, and risks described in the pull request. The author responds to comments and updates the branch.

## Required GitHub branch protection

Configure `main` and `develop` to require a pull request before merging, at least one approval from someone other than the author, and resolution of review conversations. Enable the relevant test and build checks when they are available. Block force pushes and deletion on these branches.

## Branch naming

Use lowercase branch names. The persistent developer branches are `dev1` through `dev5`. Keep temporary branch names short and descriptive, and do not include personal names.

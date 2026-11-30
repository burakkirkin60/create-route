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

Use the matching `feature/devN` branch to organize your work. Keep developer branches based on and synchronized with `develop`. To reduce conflicts, coordinate before editing the same files.

## Repository permissions and direct access

- Collaborators with GitHub `Write` permission can fetch/pull and push to any unprotected branch, including `main`, `develop`, developer branches, and shared feature branches.
- The repository owner keeps `Admin` access for repository settings.
- Pending invitations do not grant active access; invitees must accept first.
- The repository currently has no branch protection or rulesets. Direct pushes are allowed.

## Shared feature branches

- `feature/integration` can combine work from `feature/dev1` through `feature/dev5`.
- `feature/testing` can be used to test a combined candidate before it reaches `develop`.
- These branches are optional collaboration tools based on `develop`.

## Pull requests and reviews

- Pull requests are optional. Developers may push changes directly to the target branch.
- Reviewer approval and code review are not required before a pull request is merged.
- If you open a pull request, use a clear title with a type prefix such as `feat:`, `fix:`, `docs:`, `refactor:`, `test:`, or `chore:`.
- Describe the purpose, link a related issue when available, and list tests or manual checks performed.
- Running available tests, lint checks, and builds is recommended, but these checks are not currently enforced as merge requirements.

## Suggested workflow

For work that benefits from separate integration and testing stages, use this optional path:

`feature/devN` → `feature/integration` → `feature/testing` → `develop` → `main`

You may instead push directly to the branch where the change belongs. Keep the persistent developer and shared branches for future work.

## Branch naming

Use lowercase names:

- `dev1` through `dev5` for developer branches
- `feature/dev1` through `feature/dev5` for developer updates
- `feature/integration` for combined work
- `feature/testing` for the test candidate
- `bugfix/<issue-id>-<short-description>` for isolated bug fixes
- `chore/<short-description>` for maintenance

Keep temporary branch names short and descriptive. Do not include personal names.

# Contributing

## Branches and access

- `main` contains release-ready code.
- `develop` is the shared integration branch.
- `dev1` through `dev5` are the assigned developer branches. Dev1–Dev5 have the same general developer role.

Team members with GitHub `Write` access can clone, fetch, pull, and push to every branch, including `main` and `develop`. Use your assigned `devN` branch for day-to-day work and coordinate before changing a shared branch.

## Recommended workflow

1. Pull the latest version of your assigned `devN` branch.
2. Make and commit your changes on that branch.
3. Push your changes to `devN`.
4. Integrate completed work into `develop`, then move release-ready work from `develop` to `main`.

The suggested flow is `devN` → `develop` → `main`. Developers may push directly to any branch they can access. Pull requests are optional and can be used when the team wants a discussion or review before integrating work.

## Optional pull request guidance

When using a pull request:

- Use the repository pull request template.
- Use a clear title with a type prefix such as `feat:`, `fix:`, `docs:`, `refactor:`, `test:`, or `chore:`.
- Describe the purpose, link a related issue, and list tests or manual checks.
- Keep the change focused and include screenshots for user-interface changes when useful.
- Ask a teammate to review the change when appropriate and resolve their comments before merging.

Reviews and checks are team recommendations; GitHub does not require a pull request, approval, or status check before a normal push to `main` or `develop`.

## Current branch safeguards

The active GitHub ruleset applies to `main` and `develop`. It blocks branch deletion and force pushes. It permits normal direct pushes and does not require pull requests or approvals.

## Branch naming

Use the assigned persistent branches `dev1` through `dev5`. The current workflow does not use `feature/*` branches. Use lowercase, short, descriptive names for any other temporary branch and do not include personal names.

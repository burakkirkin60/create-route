# Create Route

## Technology stack

- Mobile app: Flutter with Dart
- Backend: NestJS with TypeScript
- Database: MySQL

## Branches and access

- `main`: release-ready code
- `develop`: shared integration branch
- `dev1` through `dev5`: assigned developer branches

Team members with GitHub `Write` access can pull and push to all branches, including `main` and `develop`. Use your assigned `devN` branch for day-to-day work and coordinate before changing shared branches.

The recommended integration flow is `devN` → `develop` → `main`. Direct pushes are allowed. Pull requests and reviews are optional team practices, not GitHub requirements. The current workflow does not use `feature/*` branches.

GitHub blocks branch deletion and force pushes on `main` and `develop`, but permits normal direct pushes. See [CONTRIBUTING.md](CONTRIBUTING.md) for the team workflow and optional review guidance.

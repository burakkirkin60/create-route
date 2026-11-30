# Project Structure Implementation Plan

## Context

The design uses one repository with a Flutter/Dart mobile app under `apps/mobile`, a NestJS/TypeScript API under `apps/api`, and MySQL for API persistence. The API uses the `mysql2` driver for an initial connection check; an ORM and product schema remain open.

## Steps

1. Add root setup documentation, editor defaults, and ignore rules for generated files and local secrets.
2. Add the minimal Flutter package entry point, analyzer configuration, and feature-oriented source layout.
3. Replace the Dart/Shelf API starter with a minimal NestJS application, a MySQL connection health check, and local Compose/environment examples.
4. Document the repository structure, dependencies, setup commands, and naming conventions for the team.

## Verification

- Read back each changed or created file from `feature/project-structure`.
- Confirm that repository content is in English, local secret files are ignored, and documentation matches the actual package structure.
- Runtime checks are not claimed unless run in an environment with the Node.js, npm, Docker, Flutter, and Dart requirements installed.

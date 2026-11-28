# API

The Create Route backend will live in this directory in the same repository as the Flutter client.

## Stack decision pending

The backend language, runtime, framework, package manager, and database have not been selected. Agree on those choices with the team before adding a manifest or generated application code.

Once selected, document the required runtime version and the install, run, test, and build commands here. Keep backend dependencies and configuration inside `apps/api/`.

## Secrets

Load credentials from local ignored environment files or an approved secrets manager. Commit sanitized `.env.example` templates only. Never commit real API keys, database passwords, signing material, or production credentials.

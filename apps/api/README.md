# API

The Create Route backend is a NestJS application written in TypeScript. It uses MySQL for persistence and the `mysql2` driver for the initial database connection and health check. An ORM and product data schema have not been selected yet.

## Requirements

- Node.js on an active LTS release and npm. See the [NestJS prerequisites](https://docs.nestjs.com/first-steps#prerequisites).
- Docker Desktop or Docker Engine with Compose for the included local MySQL service.

## Run locally

From this directory, create a local environment file and start MySQL:

```powershell
Copy-Item .env.example .env
docker compose up -d mysql
docker compose ps
```

On macOS/Linux, use `cp .env.example .env` for the first command. Wait until the MySQL service is healthy, then install dependencies and run the API:

```sh
npm ci
npm run start:dev
```

The API listens on `127.0.0.1:3000`. The `GET /health` endpoint runs a simple MySQL query and returns a healthy response when the database connection works.

To stop the local database without deleting its data:

```sh
docker compose down
```

## Configuration

The local settings are loaded from `.env`:

| Variable | Purpose | Local default |
| --- | --- | --- |
| `HOST` | API bind address | `127.0.0.1` |
| `PORT` | API port | `3000` |
| `DB_HOST` | MySQL host | `127.0.0.1` |
| `DB_PORT` | MySQL port | `3306` |
| `DB_USER` | Local application database user | `create_route` |
| `DB_PASSWORD` | Local application database password | See `.env.example` |
| `DB_NAME` | Database created by Compose | `create_route` |
| `MYSQL_ROOT_PASSWORD` | Local MySQL root password for Compose | See `.env.example` |
| `MAPBOX_ACCESS_TOKEN` | Mapbox token used by the server to call the Directions API | Empty; set your own token |
| `GEOAPIFY_API_KEY` | Geoapify Places API key used by the server | Empty; set your own key |
| `WIKIMEDIA_CONTACT` | Contact address sent to Wikimedia APIs (not a secret) | Empty; set a project contact |

The sample values are for local development only. Replace them locally as needed; do not use them in shared or production environments. Keep `.env` out of version control and commit only sanitized `.env.example` files.

## Project conventions

- Keep the NestJS entry point in `src/main.ts` and the root module in `src/app.module.ts`.
- Group each API capability under its own `src/<feature>/` directory when it is added.
- Keep database connection code under `src/database/`; do not add ORM or schema layers before they are agreed.
- Keep dependencies in `package.json` and commit the generated `package-lock.json`.
- Use kebab-case for TypeScript filenames, PascalCase for classes, and camelCase for variables and methods.
- Keep secrets out of source files and pull requests.

## Endpoints

| Method and path | Purpose |
| --- | --- |
| `GET /health` | Runs a simple MySQL query and reports the database connection. |
| `POST /routes/calculate` | Calculates a driving route between two points with the Mapbox Directions API (`mapbox/driving`). |

`POST /routes/calculate` takes `origin` and `destination`, each an object with `lat` and `lng`, and returns both points, `distanceMeters`, `durationSeconds`, and a GeoJSON `geometry` (`LineString` with `[lng, lat]` coordinates). It needs `MAPBOX_ACCESS_TOKEN` in `.env`; without it the endpoint returns HTTP 503. See [Routing service selection](../../docs/architecture/routing-service-selection.md) for why Mapbox was chosen.

Add further product routes and the database schema after their requirements are agreed.

See [Coding Standards and Dependency Management](../../docs/engineering/coding-standards.md) and [Secrets Management](../../docs/engineering/secrets-management.md) for repository-wide guidance.

`POST /places/nearby`, `POST /places/nearby/normalized`, `POST /places/along-route` and `POST /places/media` return tourist places from Geoapify, enriched with Wikipedia/Wikimedia descriptions and photos. They need `GEOAPIFY_API_KEY`. Geoapify calls are limited per UTC day by a counter stored in the MySQL `api_usage` table (created on startup); if the budget is used up or the database cannot be reached, the API stops calling Geoapify. Request and response formats are in [Places integration](../../docs/architecture/places-integration.md).

# Market Hub Database and Container Guide

This document explains how PostgreSQL is used during Market Hub development and testing, how the Apple containers fit into the system, and how to diagnose or change the setup safely.

## The mental model

During normal development, only PostgreSQL is containerized. Market Hub itself runs directly on macOS through Xcode or Swift Package Manager.

```text
Development

Market Hub on macOS
        |
        | TCP 127.0.0.1:55432
        v
markethub-postgres-dev container
        |
        v
markethub-postgres-dev-data named volume


Tests

swift test on macOS
        |
        | TCP 127.0.0.1:55433
        v
markethub-postgres-test container
        |
        v
markethub-postgres-test-data named volume
```

The important parts are:

- The **container** is the running PostgreSQL process and its disposable Linux environment.
- The **named volume** holds the actual PostgreSQL files. It survives container stops and container deletion.
- The **published port** makes PostgreSQL reachable from Market Hub running on macOS.
- The **environment file** tells both PostgreSQL and Market Hub which database, user, password, host, and port to use.
- The **migration code** defines and evolves the database schema.

Development and testing are intentionally separate. They use different containers, ports, users, databases, networks, and volumes. Tests must never connect to the development database.

## Current environments

| Purpose | Container | Host address | Database | Network | Persistent volume | Configuration |
| --- | --- | --- | --- | --- | --- | --- |
| Development | `markethub-postgres-dev` | `127.0.0.1:55432` | `markethub_dev` | `markethub-dev` | `markethub-postgres-dev-data` | `.env.development` |
| Tests | `markethub-postgres-test` | `127.0.0.1:55433` | `markethub_test` | `markethub-test` | `markethub-postgres-test-data` | `.env.testing` |

Both containers currently use `docker.io/library/postgres:18-alpine` and are limited to 2 CPUs and 2 GB of memory.

Port 5432 is already used by a separate PostgreSQL installation on this Mac. Market Hub therefore uses 55432 and 55433 on the host. PostgreSQL still listens on its normal port 5432 inside each container.

## Normal day-to-day workflow

### Starting work

Start the Apple container system if it is not already running:

```bash
container system start
```

Start the development database if it is stopped:

```bash
container start markethub-postgres-dev
```

`container start` reports an error if the database is already running; that is harmless. Check the state with:

```bash
container list --all
```

Wait until PostgreSQL is ready:

```bash
container exec markethub-postgres-dev \
  pg_isready --username markethub_dev --dbname markethub_dev
```

Run Market Hub from the repository root:

```bash
swift run MarketHub serve --env development
```

Vapor loads `.env.development`, connects to `127.0.0.1:55432`, and uses the development database.

When launching from Xcode, set the scheme's working directory to the repository root. Vapor discovers its environment files relative to the working directory.

### Running tests

Make sure the test database is running:

```bash
container start markethub-postgres-test
```

Then run:

```bash
swift test
```

The tests create `Application` with the `.testing` environment, so Vapor loads `.env.testing` and connects to `127.0.0.1:55433`.

The current test helper performs this lifecycle for every test:

1. Connect to the test database.
2. Run all registered migrations with `autoMigrate()`.
3. Insert test fixtures and execute the test.
4. Revert all registered migrations with `autoRevert()`.

The database-backed test suite is serialized, so tests do not concurrently create and drop the same schema. No manual migration command is needed before `swift test`.

### Finishing work

It is safe to leave the database containers running. To release their CPU and memory, stop them gracefully:

```bash
container stop markethub-postgres-dev
container stop markethub-postgres-test
```

Stopping a container does not delete its data.

## When migrations are needed

Market Hub uses Fluent migrations as the source of truth for the schema.

- [`configure.swift`](Sources/MarketHub/configure.swift) configures the database and registers migrations.
- [`CreateCandles.swift`](Sources/MarketHub/Migrations/CreateCandles.swift) defines the current `candles` table.
- [`DatabaseCandle.swift`](Sources/MarketHub/DatabaseModels/DatabaseCandle.swift) maps Swift properties to that table.

Run development migrations:

```bash
swift run MarketHub migrate --yes
```

Run this command when:

- the development volume is new or was reset;
- a new migration was added;
- the current branch contains migrations that have not yet been applied locally.

It is not necessary before every application start. Fluent stores migration history in the database and only applies migrations that have not run.

To change the schema:

1. Add a new type conforming to `AsyncMigration`.
2. Register it in `configure(_:)` after the migrations it depends on.
3. Update the corresponding Fluent model.
4. Run the migration against development.
5. Run the test suite against the test database.

Do not rewrite an old migration after it has been used by other developers or deployed. Add a new migration that moves the existing schema forward. This preserves a deterministic upgrade path for existing databases.

Reverting a production migration can destroy data. Treat `migrate --revert` as a deliberate recovery operation, not a routine development command.

## Configuration and credentials

The application reads these variables in `configure.swift`:

| Variable | Meaning |
| --- | --- |
| `DATABASE_HOST` | Address Market Hub connects to |
| `DATABASE_PORT` | Published host port during local development |
| `DATABASE_USERNAME` | PostgreSQL login used by Market Hub |
| `DATABASE_PASSWORD` | Password used by Market Hub |
| `DATABASE_NAME` | Database used by Market Hub |

The official PostgreSQL image reads these variables during initial database creation:

| Variable | Meaning |
| --- | --- |
| `POSTGRES_USER` | Initial PostgreSQL role |
| `POSTGRES_PASSWORD` | Initial role password |
| `POSTGRES_DB` | Initial database |
| `POSTGRES_INITDB_ARGS` | Extra `initdb` options, currently enabling data checksums |

The distinction matters: `DATABASE_*` configures the Market Hub client every time it starts. `POSTGRES_*` initializes PostgreSQL only when its data directory is empty.

Changing `POSTGRES_PASSWORD` in an environment file does **not** change the password stored in an existing database volume. Change the role with SQL or intentionally reset the volume. A mismatch here normally appears as an authentication failure.

`.env.development` and `.env.testing` contain local secrets and are ignored by Git. Do not commit them. A committed `.env.example`, if added later, must contain placeholders rather than real passwords.

The current Swift configuration has fallback credentials for localhost. This is convenient but risky because a missing environment file can silently connect to the unrelated PostgreSQL server on port 5432. When a connection behaves unexpectedly, first verify the Vapor environment, working directory, and loaded database port. Before production, the application should fail at startup when required database variables are missing instead of using fallback credentials.

## Container and data lifecycle

These operations have very different effects:

| Operation | PostgreSQL process | Container definition | Database files |
| --- | --- | --- | --- |
| `container stop NAME` | Stopped gracefully | Preserved | Preserved in volume |
| `container start NAME` | Started | Reused | Reused |
| `container delete NAME` | Must be stopped, then removed | Deleted | Preserved in named volume |
| `container volume delete VOLUME` | Unaffected unless attached | Unaffected | **Permanently deleted** |

A container can be replaced while retaining its named volume. Deleting the named volume is the step that erases the database.

Apple container does not automatically remove anonymous volumes with `--rm`. Market Hub uses explicitly named volumes so that storage is visible and its lifecycle is intentional.

## Inspecting the system

List runtime resources:

```bash
container system status
container list --all
container network list
container volume list
```

Inspect a container's complete configuration, including ports, mounts, network address, and hostname:

```bash
container inspect markethub-postgres-dev
```

Read PostgreSQL logs:

```bash
container logs -n 100 markethub-postgres-dev
container logs --follow markethub-postgres-dev
```

Open an interactive PostgreSQL shell:

```bash
container exec -it markethub-postgres-dev \
  psql --username markethub_dev --dbname markethub_dev
```

Useful `psql` commands:

```text
\conninfo                show the current connection
\dt                      list tables
\d candles               describe the candles table
\d fluent                inspect Fluent's migration table
SELECT count(*) FROM candles;
\q                       quit
```

## Troubleshooting

### Connection refused or timeout

Work outward from the database:

```bash
container system status
container list --all
container logs -n 100 markethub-postgres-dev
container exec markethub-postgres-dev \
  pg_isready --username markethub_dev --dbname markethub_dev
```

Then verify that `.env.development` selects `127.0.0.1:55432`, or that `.env.testing` selects `127.0.0.1:55433`.

Check whether the expected host port is listening:

```bash
lsof -nP -iTCP:55432 -sTCP:LISTEN
lsof -nP -iTCP:55433 -sTCP:LISTEN
```

### Authentication failure

Confirm that `DATABASE_USERNAME`, `DATABASE_PASSWORD`, and `DATABASE_NAME` match the credentials with which the volume was originally initialized.

If an environment file was changed after the container was created, the existing database still has the old credentials. Either use an administrator session to run `ALTER ROLE`, or reset the affected local volume if its data is disposable.

### `relation "candles" does not exist`

The connection works, but the development schema is missing. Run:

```bash
swift run MarketHub migrate --yes
```

For tests, this usually means setup failed before `autoMigrate()` completed. Inspect the first test error and the test-container logs.

### Tests unexpectedly use development data

Stop immediately and verify:

- the test creates `Application.make(.testing)`;
- `.env.testing` exists in the process working directory;
- its port is 55433, not 55432 or 5432;
- no shell-level `DATABASE_*` variables override `.env.testing`.

Process environment variables take precedence over values in dotenv files.

### A failed test left the schema behind

The test helper attempts `autoRevert()` even after a failure, but a database or process failure can interrupt cleanup. Because the test database is disposable, reset its volume using the procedure below.

### Tests connect but assertions fail

If test output shows `Starting prepare`, `Finished prepare`, an HTTP request, and `Finished revert`, the database container, credentials, connection, and migration lifecycle are working. An expectation failure after those messages is an application or test-contract problem, not a reason to reset PostgreSQL.

Diagnose the request parsing, query construction, ordering, response status, or fixture expectation in the failing test. Reset the test database only when schema cleanup or database state is actually broken.

## Resetting an environment

Resetting deletes all data in that environment. Always verify the exact container and volume names first.

### Reset the test database

```bash
container stop markethub-postgres-test
container delete markethub-postgres-test
container volume delete markethub-postgres-test-data

container volume create markethub-postgres-test-data

container run --detach \
  --name markethub-postgres-test \
  --network markethub-test \
  --publish 127.0.0.1:55433:5432 \
  --volume markethub-postgres-test-data:/var/lib/postgresql \
  --env-file .env.testing \
  --cpus 2 \
  --memory 2G \
  docker.io/library/postgres:18-alpine
```

Wait for `pg_isready`, then run `swift test`. The tests create their own schema.

### Reset the development database

Back up anything important first. Then:

```bash
container stop markethub-postgres-dev
container delete markethub-postgres-dev
container volume delete markethub-postgres-dev-data

container volume create \
  --label com.markethub.environment=development \
  markethub-postgres-dev-data

container run --detach \
  --name markethub-postgres-dev \
  --network markethub-dev \
  --publish 127.0.0.1:55432:5432 \
  --volume markethub-postgres-dev-data:/var/lib/postgresql \
  --env-file .env.development \
  --cpus 2 \
  --memory 2G \
  docker.io/library/postgres:18-alpine
```

After PostgreSQL is ready, recreate the schema:

```bash
swift run MarketHub migrate --yes
```

## Development backups

A named volume provides persistence, not backup. Create a logical dump before a destructive schema experiment or volume reset:

```bash
container exec markethub-postgres-dev \
  pg_dump --format=custom \
  --username=markethub_dev \
  --dbname=markethub_dev \
  > /tmp/markethub-dev.dump
```

Restore a dump deliberately into the development database:

```bash
container exec -i markethub-postgres-dev \
  pg_restore --clean --if-exists \
  --username=markethub_dev \
  --dbname=markethub_dev \
  < /tmp/markethub-dev.dump
```

`--clean` drops objects represented in the dump before restoring them. Do not point this command at an environment whose current data must be retained.

## Running the application in a container

The normal debugging loop keeps Market Hub on macOS. This gives fast Swift builds, Xcode debugging, and direct access to the source tree.

For a production-like local check, Market Hub can also run as a container on the same Apple network as PostgreSQL. In that arrangement:

- `DATABASE_HOST` becomes the database container's DNS hostname, normally `markethub-postgres-dev.test`;
- `DATABASE_PORT` becomes 5432 because traffic stays inside the container network;
- the app and database must share the same network;
- the database port does not need to be published to the host unless host tools also need access;
- migrations should run as a one-off container before the server container starts.

Use `container inspect markethub-postgres-dev` to obtain the actual hostname instead of assuming an IP address. Container IP addresses are runtime details and may change.

Apple container consumes and produces standard OCI images, so the existing [`Dockerfile`](Dockerfile) remains portable. Apple container does not currently provide a built-in Compose workflow. [`docker-compose.yml`](docker-compose.yml) is a separate Docker-based workflow and is not used by the Apple containers described in this guide.

## Production direction

The local setup teaches and tests the important boundaries, but the Apple containers and local volumes are not the production database architecture.

For deployment:

- build and publish the Market Hub OCI image;
- use a managed PostgreSQL service when possible;
- keep PostgreSQL on a private network and do not publish port 5432 publicly;
- store credentials in the deployment platform's secret manager;
- require verified TLS rather than the current local-friendly `.prefer` behavior;
- use a non-superuser application role;
- use a separate migration role or release job for schema changes;
- run migrations once before starting the new application version;
- enable automated backups and point-in-time recovery, and test restores;
- monitor connections, storage, query latency, locks, and migration failures;
- pin the PostgreSQL major version and plan major upgrades explicitly.

The application-facing contract remains the same across environments: Market Hub receives database connection settings through `DATABASE_*` variables and Fluent applies ordered migrations. Only the host, credentials, TLS policy, storage implementation, and operational guarantees change.

## What PostgreSQL currently does in Market Hub

At present, PostgreSQL stores candle rows and serves the `GET /candles` endpoint. The schema enforces uniqueness across symbol, timestamp, origin, and timeframe.

The README describes future continuous exchange ingestion, but that ingestion is not implemented yet. When it is added, it should write through the same Fluent database configuration and rely on migrations for all schema changes. The development/test environment split in this document should remain unchanged.

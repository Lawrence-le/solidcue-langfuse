# SolidCue Observability (Langfuse Self-Host)

Production-ready Langfuse v3 self-host stack on Docker Compose with isolated infrastructure services.

## What this deploys

- `langfuse-web` (external port `3000`)
- `langfuse-worker` (internal only)
- `postgres` (internal only, persistent)
- `clickhouse` (internal only, persistent)
- `redis` (internal only, persistent)
- `minio` (internal only, persistent)
- `minio-init` one-shot job to create the Langfuse bucket

All stateful services use named volumes. DB/analytics components are pinned to `UTC`.

## Security defaults

- No default credentials committed.
- All secrets are placeholders in `.env.example` and must be replaced.
- Only `langfuse-web:3000` is published externally.
- Internal services are on an internal Docker network.

## Setup

1. Create env file and fill all placeholders:

```bash
cp .env.example .env
```

2. Validate configuration:

```bash
docker compose config
```

3. Start in background:

```bash
docker compose up -d
```

4. Open Langfuse at [http://localhost:3000](http://localhost:3000)

## Upgrade

1. Pull newer images:

```bash
docker compose pull
```

2. Recreate services with latest images:

```bash
docker compose up -d
```

3. Check health:

```bash
docker compose ps
```

## Backup

### Postgres backup

```bash
docker compose exec -T postgres pg_dump -U "$POSTGRES_USER" "$POSTGRES_DB" > backup-postgres.sql
```

### ClickHouse backup (logical)

Use `clickhouse-backup` for large production datasets. Minimal local snapshot example:

```bash
docker compose exec -T clickhouse clickhouse-client --query "BACKUP DATABASE default TO Disk('default', 'backup_default.zip')"
```

### MinIO object backup

```bash
docker compose exec -T minio sh -lc 'mc alias set local http://localhost:9000 "$MINIO_ROOT_USER" "$MINIO_ROOT_PASSWORD" && mc mirror local/langfuse /tmp/langfuse-backup'
```

## Restore

### Postgres restore

```bash
cat backup-postgres.sql | docker compose exec -T postgres psql -U "$POSTGRES_USER" "$POSTGRES_DB"
```

### MinIO restore

```bash
docker compose exec -T minio sh -lc 'mc alias set local http://localhost:9000 "$MINIO_ROOT_USER" "$MINIO_ROOT_PASSWORD" && mc mirror /tmp/langfuse-backup local/langfuse'
```

### ClickHouse restore

If you created a ClickHouse backup artifact, restore with the corresponding `RESTORE` command.

## Connect SolidCue app

Set these in your SolidCue application environment:

```bash
LANGFUSE_HOST=http://localhost:3000
LANGFUSE_PUBLIC_KEY=<from Langfuse project settings>
LANGFUSE_SECRET_KEY=<from Langfuse project settings>
```

Example Node/LangGraph instrumentation snippet:

```ts
import { CallbackHandler } from "langfuse-langchain";

const langfuseHandler = new CallbackHandler({
  publicKey: process.env.LANGFUSE_PUBLIC_KEY!,
  secretKey: process.env.LANGFUSE_SECRET_KEY!,
  baseUrl: process.env.LANGFUSE_HOST!,
  sessionId: "solidcue-session",
  userId: "user-123",
});

// Pass callback handler into your LangGraph/LangChain invocation
await app.invoke(
  { input: "hello" },
  { callbacks: [langfuseHandler] }
);
```

## Operations notes

- Logs are rotated (`json-file`, 10MB max, 5 files).
- Restart policy is `unless-stopped` for all long-running services.
- The MinIO bucket is created by `scripts/init-minio.sh` via `minio-init`.
- Healthcheck endpoints:
  - `langfuse-web`: `http://$(hostname):3000/api/public/health`
  - `langfuse-worker`: `http://$(hostname):3030/api/health`
- `$(hostname)` is used instead of `localhost` because these containers may not serve health endpoints on loopback in this runtime.

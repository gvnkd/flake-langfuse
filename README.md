# flake-langfuse

Nix flake that provides a [Langfuse](https://langfuse.com) NixOS module for deploying the LLM observability platform.

Langfuse is an open-source LLM observability platform for tracing, evaluating, and debugging AI applications. This module handles the full stack:

- **Docker containers** for Langfuse web UI and worker via `virtualisation.oci-containers`
- **PostgreSQL** for relational data
- **ClickHouse** for analytics and tracing
- **Redis** for caching and queues
- **MinIO** for S3-compatible object storage (events, media uploads)

## Quick Start — NixOS Module

```nix
# flake.nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.11";
    flake-langfuse.url = "github:gvnkd/flake-langfuse";
    flake-langfuse.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { nixpkgs, flake-langfuse, ... }:
    {
      nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./configuration.nix
          flake-langfuse.nixosModules.default
        ];
      };
    };
}
```

```nix
# configuration.nix
{ ... }:
{
  services.langfuse = {
    enable = true;

    # Generate secrets: openssl rand -hex 32
    nextauthSecret = "84e8ced3d8448233762c72a5ddd2f0b3...";
    salt = "9f86d081884c776535f9625d1bc5c152...";
    encryptionKey = "6b89eacbb387d5f8c5e7c5f6e55c5e3b...";

    database.password = "langfuse-db-secret-pw";
    redis.password = "langfuse-redis-secret-pw";
    clickhouse.password = "langfuse-ch-secret-pw";
    minio.secretKey = "langfuse-minio-secret-key";
  };
}
```

This enables everything with sensible defaults:

- PostgreSQL 17 on port 5432 with database `langfuse` and user `langfuse`
- ClickHouse on ports 9000 (native) / 8123 (HTTP)
- Redis on port 6379 with AOF enabled
- MinIO on port 9001 (API) / 9092 (console)
- Docker containers `langfuse-web` (port 3000) and `langfuse-worker` (port 3030)

## NixOS Module — Architecture

The module sets up the following services:

| Service | Role |
|---|---|
| `postgresql.service` | Relational database (PostgreSQL 17) |
| `clickhouse.service` | Analytics and tracing (ClickHouse) |
| `redis-langfuse.service` | Caching and queue backend (Redis) |
| `minio.service` | S3-compatible object storage (MinIO) |
| `langfuse-pg-password.service` | One-shot: sets PostgreSQL user password |
| `langfuse-minio-init.service` | One-shot: creates MinIO `langfuse` bucket |
| `docker.service` | Docker daemon (OCI containers backend) |
| `docker-langfuse-web.service` | Langfuse web UI container |
| `docker-langfuse-worker.service` | Langfuse worker container |

Startup order: PostgreSQL → ClickHouse → Redis → MinIO → `langfuse-pg-password` → `langfuse-minio-init` → Docker → `langfuse-worker` → `langfuse-web`.

## NixOS Module — Configuration Reference

All options live under `services.langfuse`.

### Core

| Option | Type | Default | Description |
|---|---|---|---|
| `enable` | `bool` | `false` | Enable the module. |
| `packageVersion` | `str` | `"3"` | Langfuse Docker image tag. |
| `webPort` | `port` | `3000` | Port for the Langfuse web UI. |
| `workerPort` | `port` | `3030` | Port for the worker health check. |
| `nextauthSecret` | `str` | `""` | NextAuth secret (`openssl rand -hex 32`). |
| `salt` | `str` | `""` | Salt for hashing (`openssl rand -hex 32`). |
| `encryptionKey` | `str` | `""` | Encryption key (`openssl rand -hex 32`). |
| `telemetry` | `bool` | `false` | Enable Langfuse telemetry. |
| `experimentalFeatures` | `bool` | `false` | Enable experimental features. |

### `headlessInit`

| Option | Type | Default | Description |
|---|---|---|---|
| `headlessInit.enable` | `bool` | `false` | Enable headless initialization (creates org, project, user on first boot). |
| `headlessInit.orgId` | `str` | `""` | Organization UUID. |
| `headlessInit.orgName` | `str` | `""` | Organization name. |
| `headlessInit.projectId` | `str` | `""` | Project UUID. |
| `headlessInit.projectName` | `str` | `""` | Project name. |
| `headlessInit.publicKey` | `str` | `""` | Public API key. |
| `headlessInit.secretKey` | `str` | `""` | Secret API key. |
| `headlessInit.userEmail` | `str` | `""` | Admin user email. |
| `headlessInit.userName` | `str` | `""` | Admin user name. |
| `headlessInit.userPassword` | `str` | `""` | Admin user password. |

### `database` (PostgreSQL)

| Option | Type | Default | Description |
|---|---|---|---|
| `database.port` | `port` | `5432` | PostgreSQL port. |
| `database.user` | `str` | `"langfuse"` | PostgreSQL user. |
| `database.password` | `str` | `""` | PostgreSQL password. |
| `database.name` | `str` | `"langfuse"` | Database name. |
| `database.dataDir` | `path` | `"/var/lib/langfuse/postgresql"` | Data directory. |

### `redis`

| Option | Type | Default | Description |
|---|---|---|---|
| `redis.port` | `port` | `6379` | Redis port. |
| `redis.password` | `str` | `""` | Redis password. |

### `clickhouse`

| Option | Type | Default | Description |
|---|---|---|---|
| `clickhouse.nativePort` | `port` | `9000` | ClickHouse native (TCP) port. |
| `clickhouse.httpPort` | `port` | `8123` | ClickHouse HTTP port. |
| `clickhouse.user` | `str` | `"default"` | ClickHouse user. |
| `clickhouse.password` | `str` | `""` | ClickHouse password. |

### `minio`

| Option | Type | Default | Description |
|---|---|---|---|
| `minio.port` | `port` | `9001` | MinIO API port (internal). |
| `minio.externalPort` | `port` | `9090` | MinIO API port (external, media uploads). |
| `minio.consolePort` | `port` | `9092` | MinIO console port. |
| `minio.accessKey` | `str` | `"minio"` | MinIO access key. |
| `minio.secretKey` | `str` | `""` | MinIO secret key (min 8 characters). |
| `minio.dataDir` | `path` | `"/var/lib/langfuse/minio"` | Data directory. |

## Example NixOS Configurations

### Minimal

```nix
services.langfuse = {
  enable = true;

  nextauthSecret = "run: openssl rand -hex 32";
  salt = "run: openssl rand -hex 32";
  encryptionKey = "run: openssl rand -hex 32";

  database.password = "changeme-db";
  redis.password = "changeme-redis";
  clickhouse.password = "changeme-ch";
  minio.secretKey = "changeme-minio-key";
};
```

### With Headless Initialization

```nix
services.langfuse = {
  enable = true;

  nextauthSecret = "hex-secret-32-bytes-here";
  salt = "hex-salt-32-bytes-here";
  encryptionKey = "hex-key-32-bytes-here";

  database.password = "secure-db-password";
  redis.password = "secure-redis-password";
  clickhouse.password = "secure-ch-password";
  minio.secretKey = "secure-minio-key";

  headlessInit = {
    enable = true;
    orgName = "My Org";
    projectName = "Production";
    publicKey = "pk-lf-...";
    secretKey = "sk-lf-...";
    userEmail = "admin@example.com";
    userName = "Admin";
    userPassword = "secure-password";
  };
};
```

## File Structure

```
flake.nix            # Flake entry point — exposes nixosModules.default
flake.lock           # Pinned dependencies
nixos-module.nix     # NixOS module (options + config)
README.md
```

## Key Decisions

- **Docker containers** — Langfuse distributes as Docker images; the module uses `virtualisation.oci-containers` with Docker backend
- **Host networking** — containers use `--network=host` for simplicity (avoids port mapping complexity with multiple internal services)
- **PostgreSQL 17** — latest stable version from nixpkgs
- **Redis AOF** — append-only mode enabled, RDB snapshots disabled for durability
- **ClickHouse** — access management disabled, restricted to localhost
- **MinIO** — auto-creates `langfuse` bucket via oneshot systemd service
- **Firewall** — opens `webPort` (3000) and `minio.externalPort` (9090) by default

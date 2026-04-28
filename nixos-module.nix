{ config, pkgs, lib, ... }:

with lib;

let
  cfg = config.services.langfuse;

  pgUrl = "postgresql://${cfg.database.user}:${cfg.database.password}@127.0.0.1:${toString cfg.database.port}/${cfg.database.name}";
  chUrl = "http://${cfg.clickhouse.user}:${cfg.clickhouse.password}@127.0.0.1:${toString cfg.clickhouse.httpPort}";
  chMigrationUrl = "clickhouse://${cfg.clickhouse.user}:${cfg.clickhouse.password}@127.0.0.1:${toString cfg.clickhouse.nativePort}";
  minioInternal = "http://127.0.0.1:${toString cfg.minio.port}";
  minioExternal = "http://localhost:${toString cfg.minio.externalPort}";

  commonEnv = {
    DATABASE_URL = pgUrl;
    SALT = cfg.salt;
    ENCRYPTION_KEY = cfg.encryptionKey;
    TELEMETRY_ENABLED = "${if cfg.telemetry then "true" else "false"}";
    LANGFUSE_ENABLE_EXPERIMENTAL_FEATURES = "${if cfg.experimentalFeatures then "true" else "false"}";

    CLICKHOUSE_MIGRATION_URL = chMigrationUrl;
    CLICKHOUSE_URL = chUrl;
    CLICKHOUSE_USER = cfg.clickhouse.user;
    CLICKHOUSE_PASSWORD = cfg.clickhouse.password;
    CLICKHOUSE_CLUSTER_ENABLED = "false";

    LANGFUSE_S3_EVENT_UPLOAD_BUCKET = "langfuse";
    LANGFUSE_S3_EVENT_UPLOAD_REGION = "us-east-1";
    LANGFUSE_S3_EVENT_UPLOAD_ACCESS_KEY_ID = cfg.minio.accessKey;
    LANGFUSE_S3_EVENT_UPLOAD_SECRET_ACCESS_KEY = cfg.minio.secretKey;
    LANGFUSE_S3_EVENT_UPLOAD_ENDPOINT = minioInternal;
    LANGFUSE_S3_EVENT_UPLOAD_FORCE_PATH_STYLE = "true";
    LANGFUSE_S3_EVENT_UPLOAD_PREFIX = "events/";

    LANGFUSE_S3_MEDIA_UPLOAD_BUCKET = "langfuse";
    LANGFUSE_S3_MEDIA_UPLOAD_REGION = "us-east-1";
    LANGFUSE_S3_MEDIA_UPLOAD_ACCESS_KEY_ID = cfg.minio.accessKey;
    LANGFUSE_S3_MEDIA_UPLOAD_SECRET_ACCESS_KEY = cfg.minio.secretKey;
    LANGFUSE_S3_MEDIA_UPLOAD_ENDPOINT = minioExternal;
    LANGFUSE_S3_MEDIA_UPLOAD_FORCE_PATH_STYLE = "true";
    LANGFUSE_S3_MEDIA_UPLOAD_PREFIX = "media/";

    LANGFUSE_S3_BATCH_EXPORT_ENABLED = "false";

    REDIS_HOST = "127.0.0.1";
    REDIS_PORT = "${toString cfg.redis.port}";
    REDIS_AUTH = cfg.redis.password;
    REDIS_TLS_ENABLED = "false";
  };
in
{
  options = {
    services.langfuse = {
      enable = mkEnableOption "Langfuse LLM observability platform";
      packageVersion = mkOption {
        type = types.str;
        default = "3";
        description = "Langfuse Docker image tag";
      };
      webPort = mkOption {
        type = types.port;
        default = 3000;
        description = "Port for the Langfuse web UI";
      };
      workerPort = mkOption {
        type = types.port;
        default = 3030;
        description = "Port for the Langfuse worker health check";
      };
      nextauthSecret = mkOption {
        type = types.str;
        default = "";
        description = "NextAuth secret (generate with openssl rand -hex 32)";
      };
      salt = mkOption {
        type = types.str;
        default = "";
        description = "Salt for hashing (generate with openssl rand -hex 32)";
      };
      encryptionKey = mkOption {
        type = types.str;
        default = "";
        description = "Encryption key (generate with openssl rand -hex 32)";
      };
      telemetry = mkOption {
        type = types.bool;
        default = false;
        description = "Enable Langfuse telemetry";
      };
      experimentalFeatures = mkOption {
        type = types.bool;
        default = false;
        description = "Enable experimental Langfuse features";
      };

      headlessInit = {
        enable = mkEnableOption "headless initialization";
        orgId = mkOption { type = types.str; default = ""; };
        orgName = mkOption { type = types.str; default = ""; };
        projectId = mkOption { type = types.str; default = ""; };
        projectName = mkOption { type = types.str; default = ""; };
        publicKey = mkOption { type = types.str; default = ""; };
        secretKey = mkOption { type = types.str; default = ""; };
        userEmail = mkOption { type = types.str; default = ""; };
        userName = mkOption { type = types.str; default = ""; };
        userPassword = mkOption { type = types.str; default = ""; };
      };

      database = {
        port = mkOption {
          type = types.port;
          default = 5432;
          description = "PostgreSQL port";
        };
        user = mkOption {
          type = types.str;
          default = "langfuse";
          description = "PostgreSQL user";
        };
        password = mkOption {
          type = types.str;
          default = "";
          description = "PostgreSQL password";
        };
        name = mkOption {
          type = types.str;
          default = "langfuse";
          description = "PostgreSQL database name";
        };
        dataDir = mkOption {
          type = types.path;
          default = "/var/lib/langfuse/postgresql";
          description = "PostgreSQL data directory";
        };
      };

      redis = {
        port = mkOption {
          type = types.port;
          default = 6379;
          description = "Redis port";
        };
        password = mkOption {
          type = types.str;
          default = "";
          description = "Redis password";
        };
      };

      clickhouse = {
        nativePort = mkOption {
          type = types.port;
          default = 9000;
          description = "ClickHouse native port";
        };
        httpPort = mkOption {
          type = types.port;
          default = 8123;
          description = "ClickHouse HTTP port";
        };
        user = mkOption {
          type = types.str;
          default = "default";
          description = "ClickHouse user";
        };
        password = mkOption {
          type = types.str;
          default = "";
          description = "ClickHouse password";
        };
      };

      minio = {
        port = mkOption {
          type = types.port;
          default = 9001;
          description = "MinIO API port";
        };
        externalPort = mkOption {
          type = types.port;
          default = 9090;
          description = "MinIO API port (external for media uploads)";
        };
        consolePort = mkOption {
          type = types.port;
          default = 9092;
          description = "MinIO console port";
        };
        accessKey = mkOption {
          type = types.str;
          default = "minio";
          description = "MinIO access key";
        };
        secretKey = mkOption {
          type = types.str;
          default = "";
          description = "MinIO secret key (min 8 characters)";
        };
        dataDir = mkOption {
          type = types.path;
          default = "/var/lib/langfuse/minio";
          description = "MinIO data directory";
        };
      };
    };
  };

  config = mkIf cfg.enable {
    virtualisation.oci-containers.backend = "docker";

    virtualisation.docker.enable = true;

    services.postgresql = {
      enable = true;
      enableTCPIP = true;
      package = pkgs.postgresql_17;
      dataDir = cfg.database.dataDir;
      settings.port = cfg.database.port;
      settings.listen_addresses = mkForce "127.0.0.1";
      ensureDatabases = [ cfg.database.name ];
      ensureUsers = [
        {
          name = cfg.database.user;
          ensureDBOwnership = true;
        }
      ];
      authentication = ''
        local all all trust
        host ${cfg.database.name} ${cfg.database.user} 127.0.0.1/32 md5
        host all all 0.0.0.0/0 md5
        host all all ::1/128 md5
        local replication all peer
        host replication all 127.0.0.1/32 scram-sha-256
        host replication all ::1/128 scram-sha-256
      '';
    };

    services.redis.servers.langfuse = {
      enable = true;
      port = cfg.redis.port;
      bind = "127.0.0.1";
      requirePassFile = if (cfg.redis.password != "") then
        pkgs.writeText "redis-password" cfg.redis.password
      else null;
      save = [];
      appendOnly = true;
    };

    services.clickhouse = {
      enable = true;
      serverConfig = {
        default_profile = "default";
        default_database = "default";
        http_port = cfg.clickhouse.httpPort;
        tcp_port = cfg.clickhouse.nativePort;
      };
      extraUsersConfig = ''
        <clickhouse>
          <users>
            <default>
              <access_management>0</access_management>
              <password>${cfg.clickhouse.password}</password>
              <networks>
                <ip>127.0.0.1</ip>
                <ip>::1</ip>
              </networks>
              <profile>default</profile>
              <quota>default</quota>
            </default>
          </users>
        </clickhouse>
      '';
    };

    services.minio = {
      enable = true;
      listenAddress = ":${toString cfg.minio.port}";
      consoleAddress = "127.0.0.1:${toString cfg.minio.consolePort}";
      dataDir = [ cfg.minio.dataDir ];
      rootCredentialsFile = pkgs.writeText "minio-creds" ''
        MINIO_ROOT_USER=${cfg.minio.accessKey}
        MINIO_ROOT_PASSWORD=${cfg.minio.secretKey}
      '';
    };

   systemd.services."langfuse-pg-password" = {
      description = "Set Langfuse PostgreSQL user password";
      after = [ "postgresql.service" ];
      requires = [ "postgresql.service" ];
      path = [ pkgs.postgresql_17 ];
      serviceConfig = {
        Type = "oneshot";
        User = "postgres";
      };
      script = ''
        psql -p ${toString cfg.database.port} -c "ALTER USER ${cfg.database.user} WITH PASSWORD '${cfg.database.password}';"
      '';
      wantedBy = [ "multi-user.target" ];
    };

    systemd.services."langfuse-minio-init" = {
      description = "Create MinIO buckets for Langfuse";
      after = [ "minio.service" ];
      requires = [ "minio.service" ];
      path = [ pkgs.minio-client ];
      serviceConfig = {
        Type = "oneshot";
        User = "root";
      };
      script = ''
        for i in $(seq 1 30); do
          if mc alias set local http://127.0.0.1:${toString cfg.minio.port} ${cfg.minio.accessKey} ${cfg.minio.secretKey} 2>/dev/null; then
            break
          fi
          sleep 1
        done
        mc mb --ignore-existing local/langfuse
      '';
      wantedBy = [ "multi-user.target" ];
    };

    systemd.tmpfiles.rules = [
      "d ${cfg.database.dataDir} 0700 postgres postgres -"
      "d ${cfg.minio.dataDir} 0700 minio minio -"
    ];

    networking.firewall.allowedTCPPorts = [
      cfg.webPort
      cfg.minio.externalPort
    ];

    virtualisation.oci-containers.containers."langfuse-web" = {
      image = "docker.io/langfuse/langfuse:${cfg.packageVersion}";
      autoStart = true;
      environment = commonEnv // {
        NEXTAUTH_URL = "http://localhost:${toString cfg.webPort}";
        NEXTAUTH_SECRET = cfg.nextauthSecret;
      } // (optionalAttrs cfg.headlessInit.enable {
        LANGFUSE_INIT_ORG_ID = cfg.headlessInit.orgId;
        LANGFUSE_INIT_ORG_NAME = cfg.headlessInit.orgName;
        LANGFUSE_INIT_PROJECT_ID = cfg.headlessInit.projectId;
        LANGFUSE_INIT_PROJECT_NAME = cfg.headlessInit.projectName;
        LANGFUSE_INIT_PROJECT_PUBLIC_KEY = cfg.headlessInit.publicKey;
        LANGFUSE_INIT_PROJECT_SECRET_KEY = cfg.headlessInit.secretKey;
        LANGFUSE_INIT_USER_EMAIL = cfg.headlessInit.userEmail;
        LANGFUSE_INIT_USER_NAME = cfg.headlessInit.userName;
        LANGFUSE_INIT_USER_PASSWORD = cfg.headlessInit.userPassword;
      });
      extraOptions = [
        "--network=host"
      ];
      dependsOn = [ "langfuse-worker" ];
    };

    virtualisation.oci-containers.containers."langfuse-worker" = {
      image = "docker.io/langfuse/langfuse-worker:${cfg.packageVersion}";
      autoStart = true;
      environment = commonEnv // {
        NEXTAUTH_URL = "http://localhost:${toString cfg.webPort}";
      };
      extraOptions = [
        "--network=host"
      ];
    };
  };
}

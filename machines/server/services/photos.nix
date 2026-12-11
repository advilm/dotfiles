{config, ...}: let
  db_hostname = "postgres-immich";
  db_port = "5432";
  db_username = "immich";
  db_database_name = "immich";

  immich_version = "v3";
  upload_location = "/zp0/photos";
  db_data_location = "/zp0/databases/immich";
in {
  services.caddy.virtualHosts = {
    "photos.adilm.net".extraConfig = ''
      reverse_proxy localhost:2283
      import geoblock
    '';
  };
  services.cloudflare-ddns.domains = [
    "photos.adilm.net"
  ];

  sops.secrets."zfs/photos_key" = {};
  disko.devices.zpool.zp0.datasets.photos = {
    type = "zfs_fs";
    mountpoint = "/zp0/photos";
    options = {
      mountpoint = "legacy";
      encryption = "aes-256-gcm";
      keyformat = "passphrase";
      keylocation = "file:///${config.sops.secrets."zfs/photos_key".path}";
      recordsize = "1M";
    };
  };

  sops.secrets."immich/db_password" = {};
  sops.templates."immich.env".content = ''
    # Database settings
    DB_PORT=${db_port}
    DB_USERNAME=${db_username}
    DB_PASSWORD=${config.sops.placeholder."immich/db_password"}
    DB_HOSTNAME=${db_hostname}
    DB_DATABASE_NAME=${db_database_name}

    POSTGRES_PASSWORD=${config.sops.placeholder."immich/db_password"}
    REDIS_HOSTNAME=redis-immich

    IMMICH_VERSION=${immich_version}
    UPLOAD_LOCATION=${upload_location}
    DB_DATA_LOCATION=${db_data_location}

    TZ = "America/Los_Angeles"
  '';

  virtualisation.arion.projects."photos".settings = {
    services = {
      immich-server = {
        service = {
          container_name = "immich-server";
          image = "ghcr.io/immich-app/immich-server:${immich_version}";
          restart = "unless-stopped";
          ports = ["2283:2283"];
          devices = ["/dev/dri:/dev/dri"];
          volumes = [
            "${upload_location}:/data"
            "/etc/localtime:/etc/localtime:ro"
            "/zp0/photos/external:/external"
          ];
          env_file = [config.sops.templates."immich.env".path];
          depends_on = ["redis" "postgres-immich"];
        };
        out.service.healthcheck.disable = false;
      };
      immich-machine-learning = {
        service = {
          container_name = "immich-machine-learning";
          image = "ghcr.io/immich-app/immich-machine-learning:${immich_version}";
          restart = "unless-stopped";
          volumes = [
            "model-cache:/cache"
          ];
          env_file = [config.sops.templates."immich.env".path];
        };
        out.service.healthcheck.disable = false;
      };
      redis = {
        service = {
          container_name = "redis-immich";
          image = "docker.io/valkey/valkey:9";
          restart = "unless-stopped";
          healthcheck.test = ["CMD" "redis-cli" "ping"];
        };
      };
      postgres-immich = {
        service = {
          container_name = "postgres-immich";
          image = "ghcr.io/immich-app/postgres:18-vectorchord0.5.3";
          restart = "unless-stopped";
          env_file = [config.sops.templates."immich.env".path];
          environment = {
            POSTGRES_USER = db_username;
            POSTGRES_DB = db_database_name;
            POSTGRES_INITDB_ARGS = "--data-checksums";
          };
          volumes = [
            "${db_data_location}:/var/lib/postgresql"
          ];
        };
        out = {
          service.shm_size = "128mb";
          service.healthcheck.disable = false;
        };
      };
    };
    docker-compose.volumes.model-cache = {};
  };
}

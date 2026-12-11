{user, config, ...}: {
  sops.secrets."ztnet/db_password" = {};
  sops.secrets."ztnet/nextauth_secret" = {};
  sops.templates."ztnet.env".content = ''
    POSTGRES_PASSWORD=${config.sops.placeholder."ztnet/db_password"}
    NEXTAUTH_SECRET=${config.sops.placeholder."ztnet/nextauth_secret"}
  '';

  services.caddy.virtualHosts = {
    "zt.adilm.net".extraConfig = ''
      reverse_proxy localhost:3000
      import geoblock
    '';
  };
  services.cloudflare-ddns.domains = [
    "zt.adilm.net"
  ];

  networking.firewall.allowedUDPPorts = [9993];

  virtualisation.arion.projects."ztnet".settings = {
    services = {
      ztnet = {
        service = {
          container_name = "ztnet";
          image = "sinamics/ztnet:latest";
          working_dir = "/app";
          volumes = [
            "/home/${user}/services/zerotier:/var/lib/zerotier-one"
          ];
          restart = "unless-stopped";
          ports = ["3000:3000"];
          environment = {
            POSTGRES_HOST = "postgres-ztnet";
            POSTGRES_PORT = 5432;
            POSTGRES_USER = "postgres";
            POSTGRES_DB = "ztnet";
            NEXTAUTH_URL = "https://zt.adilm.net";
            NEXTAUTH_URL_INTERNAL = "http://ztnet:3000";
          };
          env_file = [config.sops.templates."ztnet.env".path];
          networks = ["app-network"];
          links = ["postgres-ztnet"];
          depends_on = ["postgres-ztnet" "zerotier"];
        };
      };
      zerotier = {
        service = {
          container_name = "zerotier";
          image = "zyclonite/zerotier:1.14.2";
          hostname = "zerotier";
          restart = "unless-stopped";
          volumes = [
            "/home/${user}/services/zerotier:/var/lib/zerotier-one"
          ];
          capabilities = {
            NET_ADMIN = true;
            SYS_ADMIN = true;
          };
          devices = ["/dev/net/tun:/dev/net/tun"];
          networks = ["app-network"];
          ports = ["9993:9993/udp"];
          environment = {
            ZT_OVERRIDE_LOCAL_CONF = "true";
            ZT_ALLOW_MANAGEMENT_FROM = "172.31.255.0/29";
          };
        };
      };
      postgres-ztnet = {
        service = {
          container_name = "postgres-ztnet";
          image = "postgres:15.2-alpine";
          restart = "unless-stopped";
          env_file = [config.sops.templates."ztnet.env".path];
          environment = {
            POSTGRES_USER = "postgres";
            POSTGRES_DB = "ztnet";
          };
          volumes = [
            "/zp0/databases/ztnet:/var/lib/postgresql/data"
          ];
          networks = ["app-network"];
        };
      };
    };
    networks = {
      app-network = {
        driver = "bridge";
        ipam = {
          config = [{subnet = "172.31.255.0/29";}];
        };
      };
    };
  };
}

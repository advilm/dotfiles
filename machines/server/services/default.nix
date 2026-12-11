{
  inputs,
  config,
  pkgs,
  user,
  ...
}: {
  imports = [
    inputs.arion.nixosModules.arion
    ./photos.nix
    ./ztnet.nix
    ./home.nix
    ./adguard.nix
    ./forgejo.nix
  ];

  sops.secrets.cloudflare_api_token = {};
  services.cloudflare-ddns = {
    enable = true;
    credentialsFile = config.sops.secrets.cloudflare_api_token.path;
    provider.ipv6 = "none";
  };

  services.caddy = {
    enable = true;
    package = pkgs.caddy.withPlugins {
      plugins = [
        "github.com/caddy-dns/cloudflare@v0.2.4"
        "github.com/anujc4/caddy-geoblock@v0.1.2-0.20260619151902-7701526ffaac"
        "github.com/mholt/caddy-webdav@v0.0.0-20260127042217-fa2f366b0d75"
      ];
      hash = "sha256-Ce5Nn30QKYqf6nYJci6hA01BTqGxxGNXlhx1nrvfDH4=";
    };
    globalConfig = ''
      acme_dns cloudflare {env.CLOUDFLARE_API_TOKEN}
    '';
    extraConfig = ''
      (geoblock) {
        geoblock {
          db_path /usr/share/GeoIP/GeoLite2-Country.mmdb
          allow_countries US SA IN FJ
          blocked_status 451
          blocked_message "Not available in your region"
        }
      }
      (lan_only) {
        @lan remote_ip 192.168.8.0/24 10.0.0.0/24

        handle @lan {
          reverse_proxy {args[0]}
        }

        handle {
          respond "Forbidden" 403
        }
      }
    '';
  };
  services.caddy.virtualHosts = {
    "*.adilm.net".extraConfig = ''
      tls {
        resolvers 1.1.1.1 8.8.8.8
      }
    '';
    "*.lan.adilm.net".extraConfig = ''
      tls {
        resolvers 1.1.1.1 8.8.8.8
      }
    '';
  };

  systemd.services.caddy.serviceConfig.EnvironmentFile = [config.sops.secrets.cloudflare_api_token.path];
  networking.firewall.allowedTCPPorts = [80 443];

  virtualisation.arion.backend = "docker";
}

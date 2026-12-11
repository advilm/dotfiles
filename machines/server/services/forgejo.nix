{user, ...}: {
  services.caddy.virtualHosts = {
    "git.adilm.net".extraConfig = ''
      reverse_proxy localhost:3001
      import geoblock
    '';
  };

  services.cloudflare-ddns.domains = ["git.adilm.net"];

  networking.firewall.allowedTCPPorts = [222];

  virtualisation.arion.projects."forgejo".settings = {
    services.server = {
      service = {
        container_name = "forgejo";
        image = "codeberg.org/forgejo/forgejo:17";
        restart = "always";
        environment = {
          USER_UID = "1000";
          USER_GID = "1000";
          FORGEJO__server__ROOT_URL = "https://git.adilm.net/";
          FORGEJO__server__SSH_DOMAIN = "git.adilm.net";
          FORGEJO__server__SSH_PORT = "222";
          FORGEJO__mailer__HELO_HOSTNAME="git.adilm.net";
        };
        networks = ["forgejo"];
        volumes = [
          "/home/${user}/services/forgejo:/data"
          "/etc/localtime:/etc/localtime:ro"
        ];
        ports = ["3001:3000" "222:22"];
      };
    };

    networks.forgejo = {};
  };
}

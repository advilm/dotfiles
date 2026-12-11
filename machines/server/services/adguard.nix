{user, ...}: {
  networking.firewall = {
    allowedTCPPorts = [53];
    allowedUDPPorts = [53];
  };

  services.caddy.virtualHosts = {
    "adguard.lan.adilm.net".extraConfig = ''
      import lan_only localhost:8083
    '';
  };

  virtualisation.arion.projects."adguard-dns".settings = {
    services = {
      adguard-dns = {
        service = {
          container_name = "adguard-dns";
          image = "adguard/adguardhome:latest";
          restart = "unless-stopped";
          volumes = [
            "/home/${user}/services/adguard-dns/work:/opt/adguardhome/work"
            "/home/${user}/services/adguard-dns/conf:/opt/adguardhome/conf"
          ];
          ports = [
            "53:53/udp"
            "53:53/tcp"
            "8083:80"
          ];
        };
      };
      unbound = {
        service = {
          container_name = "unbound";
          image = "mvance/unbound:latest";
          restart = "unless-stopped";
          volumes = [
            "/home/${user}/services/unbound:/opt/unbound/etc/unbound"
          ];
        };
      };
    };
  };
}

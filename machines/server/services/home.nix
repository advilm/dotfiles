{
  user,
  config,
  ...
}: {
  services.caddy.virtualHosts = {
    "ha.lan.adilm.net".extraConfig = ''
      import lan_only localhost:8123
    '';
    "frigate.lan.adilm.net".extraConfig = ''
      import lan_only localhost:8971
    '';
    "z2m.lan.adilm.net".extraConfig = ''
      import lan_only localhost:8001
    '';
  };

  networking.firewall.allowedTCPPorts = [8554 8555];

  sops.secrets."zfs/frigate_key" = {};
  sops.secrets."frigate/rtsp_password" = {};
  sops.templates."frigate.env".content = ''
    FRIGATE_RTSP_PASSWORD=${config.sops.placeholder."frigate/rtsp_password"}
  '';
  disko.devices.zpool.zp0.datasets.frigate = {
    type = "zfs_fs";
    mountpoint = "/zp0/frigate";
    options = {
      mountpoint = "legacy";
      encryption = "aes-256-gcm";
      keyformat = "passphrase";
      keylocation = "file:///${config.sops.secrets."zfs/frigate_key".path}";
      recordsize = "1M";
    };
  };

  virtualisation.arion.projects."home".settings = {
    services = {
      homeassistant = {
        service = {
          container_name = "homeassistant";
          image = "ghcr.io/home-assistant/home-assistant:stable";
          volumes = [
            "/home/${user}/services/homeassistant:/config"
            "/etc/localtime:/etc/localtime:ro"
            "/run/dbus:/run/dbus:ro"
          ];
          restart = "unless-stopped";
          privileged = true;
          network_mode = "host";
          environment = {
            TZ = "America/Los_Angeles";
          };
        };
      };
      frigate = {
        service = {
          container_name = "frigate";
          image = "ghcr.io/blakeblackshear/frigate:stable";
          restart = "unless-stopped";
          stop_grace_period = "30s";
          privileged = true;
          devices = [
            "/dev/dri/renderD128:/dev/dri/renderD128"
            "/dev/video0:/dev/videos"
          ];
          volumes = [
            "/home/${user}/services/frigate/config:/config"
            "/zp0/frigate/media:/media/frigate"
            "/tmp/cache:/tmp/cache:rw"
            "/etc/localtime:/etc/localtime:ro"
          ];
          env_file = [config.sops.templates."frigate.env".path];
          ports = [
            "8971:8971"
            "8554:8554"
            "8555:8555/tcp"
            "8555:8555/udp"
          ];
        };
        out.service.shm_size = "480mb";
      };
      # neolink = {
      #   service = {
      #     container_name = "neolink";
      #     image = "quantumentangledandy/neolink:latest";
      #     restart = "unless-stopped";
      #     volumes = [
      #       "/home/${user}/services/neolink/config.toml:/etc/neolink.toml"
      #     ];
      #   };
      # };
      mosquitto = {
        service = {
          container_name = "mosquitto";
          image = "eclipse-mosquitto:2";
          restart = "unless-stopped";
          user = "1000:100";
          ports = [
            "1883:1883"
          ];
          volumes = [
            "/home/${user}/services/mosquitto/config:/mosquitto/config"
            "/home/${user}/services/mosquitto/data:/mosquitto/data"
            "/home/${user}/services/mosquitto/log:/mosquitto/log"
          ];
        };
      };
      zigbee2mqtt = {
        service = {
          container_name = "zigbee2mqtt";
          image = "koenkk/zigbee2mqtt:latest";
          restart = "unless-stopped";
          volumes = [
            "/home/${user}/services/zigbee2mqtt:/app/data"
            "/run/udev:/run/udev:ro"
          ];
          ports = [
            "8001:8080"
          ];
          environment = {
            TZ = "America/Los_Angeles";
          };
          devices = [
            "/dev/serial/by-id/usb-Silicon_Labs_CP2102_USB_to_UART_Bridge_Controller_0001-if00-port0:/dev/ttyACM0"
          ];
        };
      };
    };
  };
}

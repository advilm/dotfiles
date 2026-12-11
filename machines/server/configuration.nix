{
  lib,
  pkgs,
  config,
  inputs,
  ...
}: let
  zfsCompatibleKernelPackages =
    lib.filterAttrs (
      name: kernelPackages:
        (builtins.match "linux_[0-9]+_[0-9]+" name)
        != null
        && (builtins.tryEval kernelPackages).success
        && (!kernelPackages.${config.boot.zfs.package.kernelModuleAttribute}.meta.broken)
    )
    pkgs.linuxKernel.packages;
  latestKernelPackage = lib.last (
    lib.sort (a: b: (lib.versionOlder a.kernel.version b.kernel.version)) (
      builtins.attrValues zfsCompatibleKernelPackages
    )
  );
in {
  imports = [
    inputs.lanzaboote.nixosModules.lanzaboote
    inputs.disko.nixosModules.disko
    inputs.disko-zfs.nixosModules.default
    ./disko.nix
    ./services
  ];

  boot.kernelPackages = latestKernelPackage;

  hardware.facter.reportPath = ./facter.json;

  services.tlp.settings.USB_AUTOSUSPEND = 0;

  services.logind.settings.Login.HandleLidSwitch = "ignore";

  boot.kernelParams = ["i915.enable_guc=2" "usbcore.autosuspend=-1"];

  # configure zswap
  boot.zswap.enable = true;
  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 16 * 1024; # 16 GiB
    }
  ];

  # Secure Boot
  boot.loader.systemd-boot.enable = lib.mkForce false;
  boot.loader.efi.canTouchEfiVariables = true;

  boot.lanzaboote = {
    enable = true;
    pkiBundle = "/var/lib/sbctl";
  };

  # TPM based LUKS encryption
  boot.initrd.luks.devices.cryptroot = {
    device = "/dev/disk/by-partlabel/disk-system-luks";
    allowDiscards = true;
    crypttabExtraOpts = ["tpm2-device=auto"];
  };

  boot.supportedFilesystems = ["zfs"];
  boot.zfs.forceImportRoot = false;
  networking.hostId = "ec83f9b7";

  services.zfs = {
    autoScrub.enable = true;
    trim.enable = true;
    autoSnapshot.enable = true;
    zed = {
      enableMail = true;
      settings = {
        ZED_EMAIL_ADDR = ["mail@adilm.net"];
        ZED_NOTIFY_VERBOSE = true;
        ZED_EMAIL_PROG = "${pkgs.msmtp}/bin/msmtp";
      };
    };
  };

  services.smartd = {
    enable = true;
    autodetect = false;
    devices = [
      {device = "/dev/disk/by-id/wwn-0x5000cca250d493a1";}
      {device = "/dev/disk/by-id/wwn-0x5000cca23dcd69cf";}
      {device = "/dev/disk/by-id/wwn-0x5000cca22bf167a9";}
    ];
    notifications.mail = {
      enable = true;
      mailer = "${pkgs.msmtp}/bin/msmtp";
      sender = "alerts@adilm.net";
      recipient = "mail@adilm.net";
    };
  };

  systemd.services.spin-down-drive = {
    description = "Spin down spare drive";
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.hdparm}/bin/hdparm -Y /dev/disk/by-id/wwn-0x5000c500c34e28ed";
    };
  };

  sops.secrets.msmtp_password = {};
  programs.msmtp = {
    enable = true;
    accounts.default = {
      host = "mail.adilm.net";
      port = 465;
      auth = true;
      tls = true;
      tls_starttls = false;
      user = "alerts";
      passwordeval = "${lib.getExe' pkgs.coreutils "cat"} ${config.sops.secrets.msmtp_password.path}";
      from = "alerts@adilm.net";
    };
  };

  environment.systemPackages = with pkgs; [
    sbctl
    cryptsetup
    zfs
  ];

  sops = {
    defaultSopsFile = ./secrets.yaml;
    age.sshKeyPaths = ["/etc/ssh/ssh_host_ed25519_key"];
    age.keyFile = "/var/lib/sops-nix/key.txt";
    age.generateKey = true;
  };

  services.upower.enable = true;

  system.stateVersion = "25.05";
}

{config, ...}: {
  sops.secrets."zfs/media_key" = {};
  sops.secrets."zfs/databases_key" = {};
  disko = {
    devices = {
      disk.system = {
        type = "disk";
        device = "/dev/disk/by-id/nvme-KINGSTON_RBUSNS8154P3256GJ1_50026B76838DDF76";

        content = {
          type = "gpt";
          partitions = {
            ESP = {
              size = "512M";
              type = "EF00";
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot";
                mountOptions = ["umask=0077"];
              };
            };

            luks = {
              size = "100%";
              content = {
                type = "luks";
                name = "cryptroot";

                settings = {
                  allowDiscards = true; # good for NVMe
                };

                content = {
                  type = "filesystem";
                  format = "ext4";
                  mountpoint = "/";
                };
              };
            };
          };
        };
      };

      disk.hdd1 = {
        type = "disk";
        device = "/dev/disk/by-id/wwn-0x5000cca250d493a1";
        content = {
          type = "gpt";
          partitions.zfs = {
            size = "100%";
            content = {
              type = "zfs";
              pool = "zp0";
            };
          };
        };
      };

      disk.hdd2 = {
        type = "disk";
        device = "/dev/disk/by-id/wwn-0x5000cca23dcd69cf";
        content = {
          type = "gpt";
          partitions.zfs = {
            size = "100%";
            content = {
              type = "zfs";
              pool = "zp0";
            };
          };
        };
      };

      disk.hdd3 = {
        type = "disk";
        device = "/dev/disk/by-id/wwn-0x5000cca22bf167a9";
        content = {
          type = "gpt";
          partitions.zfs = {
            size = "100%";
            content = {
              type = "zfs";
              pool = "zp0";
            };
          };
        };
      };

      zpool.zp0 = {
        type = "zpool";

        mode = {
          topology = {
            type = "topology";
            vdev = [
              {
                mode = "raidz1";
                members = ["hdd1" "hdd2" "hdd3"];
              }
            ];
          };
        };

        rootFsOptions = {
          compression = "zstd";
          atime = "off";
        };

        datasets = {
          media = {
            type = "zfs_fs";
            mountpoint = "/zp0/media";
            options = {
              mountpoint = "legacy";
              encryption = "aes-256-gcm";
              keyformat = "passphrase";
              keylocation = "file://${config.sops.secrets."zfs/media_key".path}";
              recordsize = "1M";
            };
          };
          databases = {
            type = "zfs_fs";
            mountpoint = "/zp0/databases";
            options = {
              mountpoint = "legacy";
              encryption = "aes-256-gcm";
              keyformat = "passphrase";
              keylocation = "file://${config.sops.secrets."zfs/databases_key".path}";
              recordsize = "16K";
            };
          };
        };
      };
    };
    zfs.enable = true;
  };
}

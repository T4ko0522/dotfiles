{
  disko.devices = {
    disk.system = {
      type = "disk";
      device = "/dev/disk/by-id/nvme-eui.0000000001000000b7d6c8d248050000";
      content = {
        type = "gpt";
        partitions = {
          # The sector boundaries and partition GUIDs match the existing 512-byte-sector SSD.
          ESP = {
            priority = 1;
            label = "EFI";
            uuid = "4819ff7a-7ac2-4efa-a9bb-4a78f3b7c7d9";
            type = "EF00";
            start = "4096s";
            size = "1G";
            content = {
              type = "filesystem";
              format = "vfat";
              extraArgs = [
                "-F"
                "32"
              ];
              mountpoint = "/boot";
              mountOptions = [
                "fmask=0077"
                "dmask=0077"
              ];
            };
          };
          root = {
            label = "root";
            uuid = "21666eb8-92e9-4ce6-8b09-fd9aa7dcd63a";
            start = "2101248s";
            end = "1000215143s";
            content = {
              type = "filesystem";
              format = "ext4";
              extraArgs = [
                "-L"
                "root"
              ];
              mountpoint = "/";
            };
          };
        };
      };
    };

    # The data partition shares a disk with Windows and only needs mounting.
    nodev."/run/media/t4ko/data" = {
      device = "/dev/disk/by-uuid/772806aa-3316-463b-9f01-c576e482ff8c";
      fsType = "ext4";
      mountOptions = [
        "nofail"
        "nodev"
        "nosuid"
      ];
    };
  };
}

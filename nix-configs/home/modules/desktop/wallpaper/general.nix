{ lib, ... }:
{
  options = {
    autostart = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Restore saved wallpaper assignments when the daemon starts.";
    };

    fadeMs = lib.mkOption {
      type = lib.types.ints.unsigned;
      default = 300;
      description = "Wallpaper transition duration in milliseconds.";
    };

    cpuActiveBytes = lib.mkOption {
      type = lib.types.ints.unsigned;
      default = 2 * 1024 * 1024 * 1024;
      # The engine requires a positive CPU budget even when no limit is desired.
      apply = bytes: if bytes == 0 then 9223372036854775807 else bytes;
      description = "Active CPU memory budget in bytes. Zero selects the largest Nix integer.";
    };

    cpuCacheBytes = lib.mkOption {
      type = lib.types.ints.unsigned;
      default = 256 * 1024 * 1024;
      description = "CPU cache budget in bytes.";
    };

    gpuActiveBytes = lib.mkOption {
      type = lib.types.ints.unsigned;
      default = 0;
      description = "Active GPU memory budget in bytes. Zero disables the limit.";
    };

    gpuCacheBytes = lib.mkOption {
      type = lib.types.ints.unsigned;
      default = 256 * 1024 * 1024;
      description = "GPU cache budget in bytes.";
    };

    gpuCachePrograms = lib.mkOption {
      type = lib.types.ints.unsigned;
      default = 256;
      description = "Maximum number of cached GPU programs.";
    };

    diskCacheBytes = lib.mkOption {
      type = lib.types.ints.unsigned;
      default = 1024 * 1024 * 1024;
      description = "Disk cache budget in bytes.";
    };

    imageBuffersPerPath = lib.mkOption {
      type = lib.types.ints.between 1 4294967295;
      default = 3;
      description = "Maximum number of shared image buffers per path.";
    };

    imageBufferBytes = lib.mkOption {
      type = lib.types.ints.positive;
      default = 256 * 1024 * 1024;
      description = "Shared image buffer budget in bytes.";
    };

    operationQueue = lib.mkOption {
      type = lib.types.ints.positive;
      default = 64;
      description = "Maximum number of queued operations.";
    };

    cpuQueue = lib.mkOption {
      type = lib.types.ints.positive;
      default = 64;
      description = "Maximum number of queued CPU jobs.";
    };

    cpuQueueBytes = lib.mkOption {
      type = lib.types.ints.positive;
      default = 128 * 1024 * 1024;
      description = "Queued CPU job budget in bytes.";
    };

    controlMessageBytes = lib.mkOption {
      type = lib.types.ints.between 1 (1024 * 1024);
      default = 1024 * 1024;
      description = "Maximum control message size in bytes.";
    };

    resultHistory = lib.mkOption {
      type = lib.types.ints.positive;
      default = 4096;
      description = "Maximum number of retained request results.";
    };

    clientLeaseMs = lib.mkOption {
      type = lib.types.ints.positive;
      default = 600000;
      description = "Client lease duration in milliseconds.";
    };

    cefShutdownMs = lib.mkOption {
      type = lib.types.ints.between 1 4294967295;
      default = 5000;
      description = "CEF shutdown deadline in milliseconds.";
    };

    spanScale = lib.mkOption {
      type = lib.types.enum [
        "highest"
        "lowest"
      ];
      default = "highest";
      description = "Output scale used to render a wallpaper spanning multiple monitors.";
    };
  };
}

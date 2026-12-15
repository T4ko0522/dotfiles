{
  t4ko.wallpaper = {
    general = {
      autostart = true;
      fadeMs = 200;
      spanScale = "highest";

      cpuActiveBytes = 0;
      cpuCacheBytes = 256 * 1024 * 1024;

      gpuActiveBytes = 0;
      gpuCacheBytes = 0;
      gpuCachePrograms = 256;

      diskCacheBytes = 10 * 1024 * 1024 * 1024;
      imageBuffersPerPath = 3;
      imageBufferBytes = 256 * 1024 * 1024;

      operationQueue = 64;
      cpuQueue = 64;
      cpuQueueBytes = 128 * 1024 * 1024;

      controlMessageBytes = 1024 * 1024;
      resultHistory = 4096;
      clientLeaseMs = 600000;
      cefShutdownMs = 5000;
    };

    playback = {
      fps = 30;
      idleFpsLimit = true;
      webRenderScale = 100;
      hwdec = "auto";
      videoDecodeSize = "original";
      limitSceneBuffers = false;
      layer = "background";

      pauseOnFullscreen = true;
      fullscreenPausePerOutput = true;
      fullscreenReleaseResources = true;
      fullscreenPauseOnlyActive = false;
      fullscreenPauseIgnoreAppIds = [ ];

      audioEnabled = false;
      volume = 0;
      automute = true;
      audioProcessing = false;

      mouseEnabled = false;
      mouseTrailsEnabled = false;
      parallaxEnabled = true;
      particlesEnabled = true;

      dumpStructure = false;
      renderDebug = [ ];
    };
  };
}

{
  lib,
  buildDotnetModule,
  dotnetCorePackages,
  aria2,
  copyDesktopItems,
  glib,
  gnutar,
  gnutls,
  gst_all_1,
  gzip,
  libdecor,
  libsecret,
  libunwind,
  makeDesktopItem,
  makeWrapper,
  sdl3,
  src,
  steam,
  xdg-utils,
  xz,
  zstd,
  useSteamRun ? true,
}:

let
  version = "1.4.0.13";
  rev = "rb-v${version}";
  dotnet-sdk = dotnetCorePackages.combinePackages [
    dotnetCorePackages.sdk_10_0
    dotnetCorePackages.sdk_9_0
  ];
  dotnet-runtime = dotnetCorePackages.combinePackages [
    dotnetCorePackages.runtime_10_0
    dotnetCorePackages.runtime_9_0
  ];
in
buildDotnetModule rec {
  pname = "XIVLauncher-RB";
  inherit src version;

  nativeBuildInputs = [
    copyDesktopItems
    makeWrapper
  ];

  buildInputs = with gst_all_1; [
    gstreamer
    gst-plugins-base
    gst-plugins-good
    gst-plugins-bad
    gst-plugins-ugly
    gst-libav
  ];

  projectFile = "src/XIVLauncher.Core/XIVLauncher.Core.csproj";
  nugetDeps = ./deps.json;
  runtimeId = "linux-x64";

  inherit dotnet-sdk dotnet-runtime;

  selfContainedBuild = true;

  dotnetFlags = [
    "-p:BuildHash=${rev}"
    "-p:BuildOrigin=RFLXN/XIVLauncher.Core"
    "-p:PublishSingleFile=false"
  ];

  GITHUB_REPOSITORY = "RFLXN/XIVLauncher.Core";

  postPatch = ''
    substituteInPlace lib/FFXIVQuickLauncher/src/XIVLauncher.Common/Game/Patch/Acquisition/Aria/AriaPatchAcquisition.cs \
      --replace-fail 'ariaPath = "aria2c"' 'ariaPath = "${aria2}/bin/aria2c"'
  '';

  postInstall = ''
    install -Dm644 misc/linux_distrib/512.png $out/share/pixmaps/xivlauncher-rb.png
  '';

  postFixup =
    lib.optionalString useSteamRun (
      let
        steam-run =
          (steam.override {
            extraPkgs = pkgs: [
              pkgs.libunwind
              pkgs.sdl3
            ];
            extraProfile = ''
              unset TZ
            '';
          }).run;
      in
      ''
        substituteInPlace $out/bin/XIVLauncher.Core \
          --replace-fail 'exec' 'exec ${steam-run}/bin/steam-run'
      ''
    )
    + ''
      wrapProgram $out/bin/XIVLauncher.Core \
        --prefix PATH : ${
          lib.makeBinPath [
            aria2
            gnutar
            gzip
            xdg-utils
            xz
            zstd
          ]
        } \
        --prefix GST_PLUGIN_SYSTEM_PATH_1_0 : "$GST_PLUGIN_SYSTEM_PATH_1_0"

      # The reference to aria2 is embedded in a .NET binary and is not reliably
      # detected by Nix's runtime reference scanner.
      mkdir -p $out/nix-support
      echo ${aria2} >> $out/nix-support/depends
    '';

  executables = [ "XIVLauncher.Core" ];

  runtimeDeps = [
    sdl3
    libdecor
    libsecret
    glib
    gnutls
    libunwind
    zstd
  ];

  desktopItems = [
    (makeDesktopItem {
      name = "xivlauncher-rb";
      exec = "XIVLauncher.Core";
      icon = "xivlauncher-rb";
      desktopName = "XIVLauncher RB";
      comment = meta.description;
      categories = [ "Game" ];
      startupWMClass = "XIVLauncher.Core";
    })
  ];

  meta = {
    description = "Custom launcher for Final Fantasy XIV with RB patches";
    homepage = "https://github.com/RFLXN/XIVLauncher.Core";
    changelog = "https://github.com/RFLXN/XIVLauncher.Core/releases/tag/${rev}";
    license = lib.licenses.gpl3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "XIVLauncher.Core";
  };
}

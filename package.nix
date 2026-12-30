{ lib
, stdenv
, fetchurl
, makeWrapper
, makeDesktopItem
, copyDesktopItems
, winePackages
  # Not called "wine", or callPackage would fill in the stable 11.0.
, winePackage ? (if lib.versionAtLeast winePackages.stable.version "11.21" then winePackages.stable else winePackages.unstable)
, coreutils
, findutils
, gnugrep
, gnused
, libnotify
, p7zip
, util-linux
, xdotool
  # Where the game is kept, e.g. "$HOME/Games/FNaFWorld".
  # null: ~/.local/share/fnaf-world
, gameFolder ? null
}:

let
  # Only its d3d9.dll, for 32-bit programs
  dxvk = fetchurl {
    url = "https://github.com/doitsujin/dxvk/releases/download/v2.7.1/dxvk-2.7.1.tar.gz";
    hash = "sha256-2Fznx59X7NdlqqG55wB8uHXm/en20zHfeZvOc9UTzoc=";
  };

  wrapperArgs = [
    "--set" "FNAFWORLD_PACKAGED" "1"
    "--prefix" "PATH" ":" (lib.makeBinPath [
      winePackage coreutils findutils gnugrep gnused libnotify p7zip util-linux xdotool
    ])
  ] ++ lib.optionals (gameFolder != null) [
    # Double quotes, so that $HOME in it works.
    "--run" ''export FNAFWORLD_DIR="''${FNAFWORLD_DIR:-${gameFolder}}"''
  ];
in
stdenv.mkDerivation {
  pname = "fnaf-world";
  version = "1.0.0";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [ ./fnaf-world ./icon.png ];
  };

  nativeBuildInputs = [ makeWrapper copyDesktopItems ];
  dontConfigure = true;
  dontBuild = true;

  desktopItems = [
    (makeDesktopItem {
      name = "fnaf-world";
      desktopName = "FNaF World";
      comment = "A role-playing game with the mascots of Freddy's";
      exec = "fnaf-world";
      icon = "fnaf-world";
      categories = [ "Game" ];
      startupWMClass = "fnaf world.exe";
    })
  ];

  installPhase = ''
    runHook preInstall
    install -Dm755 fnaf-world $out/bin/fnaf-world
    install -Dm644 icon.png $out/share/icons/hicolor/256x256/apps/fnaf-world.png
    mkdir -p $out/share/fnaf-world
    tar -xzf ${dxvk} -C $out/share/fnaf-world --strip-components=2 dxvk-2.7.1/x32/d3d9.dll
    runHook postInstall
  '';

  postFixup = ''
    wrapProgram $out/bin/fnaf-world ${lib.escapeShellArgs wrapperArgs} --set FNAFWORLD_DXVK $out/share/fnaf-world/d3d9.dll
  '';

  meta = {
    description = "Setup and launcher for FNaF World (2016) with Wine; the game itself is not included";
    homepage = "https://github.com/KaleniG/fnaf-world";
    license = lib.licenses.mit;
    mainProgram = "fnaf-world";
    platforms = [ "x86_64-linux" ];
  };
}

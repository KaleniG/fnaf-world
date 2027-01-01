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
, libx11
, libxcomposite
, libxrandr
, libnotify
, p7zip
, util-linux
, xdotool
, xwayland
, zenity
, pkgsCross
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

  # Two small Windows programs that are loaded with the game, see the folder mouse
  helper = (pkgsCross.mingw-msvcrt-i686 or pkgsCross.mingw32).stdenv.mkDerivation {
    name = "fnaf-world-helper";
    src = ./mouse;
    buildPhase = ''
      $CC -O2 -Wall -Wextra -static -o start.exe start.c
      $CC -O2 -Wall -Wextra -static -shared -o mouse.dll mouse.c
    '';
    installPhase = "install -Dm644 -t $out start.exe mouse.dll";
  };

  wrapperArgs = [
    "--set" "FNAFWORLD_PACKAGED" "1"
    "--prefix" "PATH" ":" (lib.makeBinPath [
      winePackage coreutils findutils gnugrep gnused libnotify p7zip util-linux xdotool xwayland zenity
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
    fileset = lib.fileset.unions [ ./fnaf-world ./icon.png ./frame.c ./cover.c ./mouse ];
  };

  nativeBuildInputs = [ makeWrapper copyDesktopItems ];
  buildInputs = [ libx11 libxrandr libxcomposite ];
  dontConfigure = true;
  buildPhase = ''
    runHook preBuild
    $CC -O2 -Wall -Wextra -shared -fPIC -o frame.so frame.c -ldl
    $CC -O2 -Wall -Wextra -o cover cover.c -lX11 -lXrandr -lXcomposite
    runHook postBuild
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "fnaf-world";
      desktopName = "FNaF World";
      comment = "A role-playing game with the mascots of Freddy's";
      exec = "fnaf-world choose";
      icon = "fnaf-world";
      categories = [ "Game" ];
      startupWMClass = "fnaf world.exe";
      actions.full = { name = "Play in Full Screen"; exec = "fnaf-world play"; };
      actions.window = { name = "Play in a Small Window"; exec = "fnaf-world window"; };
    })
  ];

  installPhase = ''
    runHook preInstall
    install -Dm755 fnaf-world $out/bin/fnaf-world
    install -Dm644 icon.png $out/share/icons/hicolor/256x256/apps/fnaf-world.png
    mkdir -p $out/share/fnaf-world
    tar -xzf ${dxvk} -C $out/share/fnaf-world --strip-components=2 dxvk-2.7.1/x32/d3d9.dll
    install -Dm755 frame.so $out/libexec/fnaf-world/frame.so
    install -Dm755 cover $out/libexec/fnaf-world/cover
    runHook postInstall
  '';

  postFixup = ''
    wrapProgram $out/bin/fnaf-world ${lib.escapeShellArgs wrapperArgs} --set FNAFWORLD_DXVK $out/share/fnaf-world/d3d9.dll --set FNAFWORLD_FRAME $out/libexec/fnaf-world/frame.so --set FNAFWORLD_COVER $out/libexec/fnaf-world/cover --set FNAFWORLD_HELPER ${helper}
  '';

  meta = {
    description = "Setup and launcher for FNaF World (2016) with Wine; the game itself is not included";
    homepage = "https://github.com/KaleniG/fnaf-world";
    license = lib.licenses.mit;
    mainProgram = "fnaf-world";
    platforms = [ "x86_64-linux" ];
  };
}

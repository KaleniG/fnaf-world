<p align="center"><img src="icon.png" width="128" alt=""></p>

<h1 align="center">FNaF World</h1>

*FNaF World* (2016) by Scott Cawthon is a colorful role-playing game with the characters of *Five
Nights at Freddy's*. This runs the Windows version on Linux with Wine.

- [What you need](#what-you-need)
- [NixOS](#nixos) · [Debian, Ubuntu, Mint](#debian-ubuntu-mint) · [Fedora](#fedora) ·
  [Arch](#arch) · [Other Linux](#other-linux) · [Windows](#windows) · [macOS](#macos)
- [Playing](#playing)
- [How it works](#how-it-works)
- [If something doesn't work](#if-something-doesnt-work)
- [Licenses](#licenses)

## What you need

The game itself, `FNaF World.7z`. It is not in the git repository; the zip version of this project
has it, unpacked, in the folder `Game`.

| File | SHA-256 |
| --- | --- |
| `FNaF World.exe` | `a68179abc737edf84b189ef9ebdf86857fbbdbeda656ecd9ab355f60e9806cef` |

Also about 0.7 GB of disk space. The graphics card needs a driver with Vulkan 1.3; everything from
about the last ten years has one.

## NixOS

To just try it, without installing anything on your system (needs flakes turned on):

```sh
nix run github:KaleniG/fnaf-world -- install ~/Downloads/"FNaF World.7z"
nix run github:KaleniG/fnaf-world
```

To install it, add the flake and turn it on:

```nix
# flake.nix
inputs.fnaf-world = {
  url = "github:KaleniG/fnaf-world";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

```nix
# NixOS configuration
imports = [ inputs.fnaf-world.nixosModules.default ];
programs.fnaf-world.enable = true;
hardware.graphics.enable32Bit = true;  # the game is a 32-bit program
```

or, with Home Manager:

```nix
imports = [ inputs.fnaf-world.homeManagerModules.default ];
programs.fnaf-world.enable = true;
```

Rebuild, then install the game itself once:

```sh
fnaf-world install ~/Downloads/"FNaF World.7z"
```

After that, *FNaF World* is in your app menu.

From the zip, without GitHub: `url = "path:/where/you/unpacked/it";`, or `nix run path:. -- install`
and then `nix run path:.` in the unpacked folder.

Options, with their defaults:

```nix
programs.fnaf-world = {
  gameFolder = null;  # where the game goes; e.g. "$HOME/Games/FNaFWorld"
                      # null: ~/.local/share/fnaf-world
  package = …;        # the launcher itself
};
```

There is also `overlays.default`, which adds `pkgs.fnaf-world`.

## Debian, Ubuntu, Mint

```sh
sudo dpkg --add-architecture i386 && sudo apt update
sudo apt install wine wine32:i386 7zip xdotool gcc libx11-dev xwayland gcc-mingw-w64-i686 libxrandr-dev libxcomposite-dev zenity mesa-vulkan-drivers:i386 curl
```

Then, in the folder with this README:

```sh
./fnaf-world install    # with the file or a folder behind it, if it is somewhere else
./fnaf-world menu       # adds it to your app menu
./fnaf-world            # starts it
```

## Fedora

```sh
sudo dnf install wine 7zip xdotool gcc libX11-devel xorg-x11-server-Xwayland mingw32-gcc libXrandr-devel libXcomposite-devel zenity mesa-vulkan-drivers.i686 curl
```

Then the same three commands as for [Debian](#debian-ubuntu-mint).

## Arch

```sh
sudo pacman -S wine 7zip xdotool gcc libx11 xorg-xwayland mingw-w64-gcc libxrandr libxcomposite zenity lib32-vulkan-icd-loader curl
```

Then the same three commands as for [Debian](#debian-ubuntu-mint).

## Other Linux

Install Wine 10 or newer with support for 32-bit programs, and `7z` (or `bsdtar`) for the archive,
`xdotool`, `gcc` with the headers of X11, `Xwayland`, `zenity`, `i686-w64-mingw32-gcc`, a 32-bit
Vulkan driver. Then use the same three commands as for [Debian](#debian-ubuntu-mint).

## Windows

The script isn't for it. Unpack the file and start `FNaF World.exe`. Not tested here.

## macOS

[CrossOver](https://www.codeweavers.com/crossover) may run it, with the same steps as on Windows.
Not tested here.

## Playing

Walk with W, A, S, D, everything else with the mouse. Escape or Alt + F4 leaves the game.

**Full screen or a small window:** the game asks when it starts. To skip the question, right-click
the game in the app menu, or run `fnaf-world play` or `fnaf-world window`. The game's picture has
800x480 points, and the window shows it at twice that size; for another size, put it behind, for
example `fnaf-world window 1200x720`. The window needs a desktop with Wayland.

All commands:

```
fnaf-world                  start the game; asks whether to use full screen or a window
fnaf-world play             start it in full screen
fnaf-world window [SIZE]    start it in a window, 1600x960 if you don't say how large
fnaf-world install [FILE]   set everything up
fnaf-world menu             add the game to the app menu (not needed on NixOS)
fnaf-world status           show what is installed where
```

Everything, also your progress, is in `~/.local/share/fnaf-world`; to keep it somewhere else, set
`FNAFWORLD_DIR` to that folder, or `gameFolder` on [NixOS](#nixos). To remove everything, delete
that folder and, if you used `menu`, also `~/.local/share/applications/fnaf-world.desktop` and
`~/.local/share/icons/hicolor/256x256/apps/fnaf-world.png`.

## How it works

The game gets a Wine folder of its own. Only one bit in the installed copy is changed, see the next
paragraph.

**Memory.** Windows gives old programs 2 GB of memory. With Wine, that isn't enough for all the
pictures and sounds of this game, and it would crash in the middle of playing. One bit at the start
of a program says that it can handle 4 GB. The script sets it before the game starts.

**DXVK.** With Wine's own Direct3D 9, the lower half of the picture stays black in games made with
this engine. [DXVK](https://github.com/doitsujin/dxvk) draws it right. The Nix package brings it;
elsewhere, `install` downloads it.

**The small window.** The game itself only knows full screen. For the window, it gets an X server of
its own (`Xwayland`), which is that window: the game fills its screen as always, and that is just
the window. `frame.c` gives the window the name and icon of the game, and keeps its size.

**While it starts,** the game shows a small window and white areas before its picture. `cover.c`, a
small program, keeps the screen black until the picture is there.

**The mouse.** The engine of this game can draw a mouse pointer of its own. Then it holds the real
mouse in the middle of the screen and moves the pointer by as much as the mouse moves away from
there. With a mouse that only knows places, as in a virtual machine, it doesn't move at all.
`mouse/start.c` starts the game with `mouse/mouse.c` loaded into it, which puts the pointer where
the mouse is. This only changes the game in memory.

**Full screen.** The game makes its window as large as the desktop, but GNOME's bar would stay above
it. The script tells the desktop that the window is meant to be full screen.

Tested in December 2026 with Wine 11.21 on NixOS with GNOME. The other systems are not tested.

## If something doesn't work

- **"the game is already open", but it isn't:** something of Wine is still running;
  `WINEPREFIX=~/.local/share/fnaf-world/wine wineserver -k` ends it.
- **To see what Wine says:** start it from a terminal with `WINEDEBUG=` in front; the messages are then
  in `wine.log` in the game's folder.

## Licenses

- The script, the Nix files and this text: [MIT](LICENSE).
- The game and its pictures, including the one in `icon.png`: © Scott Cawthon. This project has nothing to do
  with them. Please don't upload the game here or ask for it in the issues.
- DXVK: [zlib license](https://github.com/doitsujin/dxvk/blob/master/LICENSE), by its authors.

`./make-zip "FNaF World.7z"` packs this project together with the game into a zip in `dist/`, or in the
folder you name behind it, for your own computers (needs `zip` and `7z`).

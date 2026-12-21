# Beyond-All-Reason (Multi-Monitor UI Fork)

> **Release branch:** `release/multiwin` — drop-in multi-monitor **Dual-Window** release packaging (`.zip` engine builds + standalone user-widget bundle) for official Beyond All Reason installs. For the clean upstream PR branches, see [`feat/secondary-monitor-ui`](https://github.com/RufusIbiza/Beyond-All-Reason/tree/feat/secondary-monitor-ui) and [`RufusIbiza/RecoilEngine` (`feat/secondary-monitor-window`)](https://github.com/RufusIbiza/RecoilEngine/tree/feat/secondary-monitor-window).

## Multi-Monitor UI Features

- **In-Game Video Settings** (`luaui/Include/options/rows/gfx.lua`, `luaui/Include/options/model.lua`):
  - **Monitors** selector above Resolution: `Single`, `Stretched-Window` (built-in dual-screen span), and `Dual-Window` (independent OS window per monitor).
  - Per-monitor resolution dropdowns (**Main Monitor Resolution** & **Secondary Monitor Resolution**) in Dual-Window mode, and combined **Stretched Resolution** in Stretched-Window mode.
  - **Swap Displays** button to flip which monitor shows the main 3D battlefield vs. the minimap and tactical UI.
- **Secondary Display Widgets** (`luaui/Widgets/gui_secondary_*.lua`):
  - `gui_secondary_monitor.lua` — Coordinator managing secondary-window draw/mouse routing, layout split, and hover-tooltip cleanup when moving the cursor back to the main screen.
  - `gui_secondary_buildmenu.lua` — Expanded build palette (non-paginated grid) on the secondary monitor.
  - `gui_secondary_ordermenu.lua` — Scaled command palette positioned on the right side of the secondary UI area.
  - `gui_secondary_info.lua` — Unit info / tooltip details panel sized for the secondary display.
  - `gui_secondary_advplayerslist.lua` — Player stats, music player, and FPS counter stack.
  - `gui_secondary_unitgroups.lua` & `gui_secondary_idle_builders.lua` — Unit groups and idle constructors panels on the secondary display.
  - `gui_secondary_player_tv.lua` — Pins the spectator "what player sees" button cleanly to the bottom-left of the primary display.

### Quick Install (on top of an existing official BAR install)

Download the latest release from the [**Releases page**](https://github.com/RufusIbiza/Beyond-All-Reason/releases) (contains the Linux & Windows multi-window Recoil `2026.09.03` engine builds plus `bar-multiwin-widgets.zip`):

1. Make sure you already have official Beyond All Reason installed (handles your account, maps, and game updates).
2. Extract your platform's engine `.zip` archive into your BAR data folder at `engine/recoil_2026.09.03_multiwin/`:
   - **Linux (Flatpak):** `~/.var/app/info.beyondallreason.bar/data/engine/recoil_2026.09.03_multiwin/`
   - **Linux (AppImage):** `~/.local/share/Beyond All Reason/data/engine/recoil_2026.09.03_multiwin/`
   - **Windows (experimental):** `%LOCALAPPDATA%\Programs\Beyond-All-Reason\data\engine\recoil_2026.09.03_multiwin\`
3. Extract `bar-multiwin-widgets.zip` directly into your BAR data folder (this places the 8 `gui_secondary_*.lua` widgets into `LuaUI/Widgets/` and adds `bar-multiwin.sh` / `bar-multiwin.bat`).
4. Launch using `bar-multiwin.sh` (Linux — set `BAR_DATA_DIR` if using AppImage, or `SDL_VIDEODRIVER=x11` on X11) or `bar-multiwin.bat` (Windows).
5. In-game, open **Settings → Custom / Plugins → Monitors** and choose **Dual-Window** (when running the full BAR fork / after upstream merge, these controls appear directly under **Settings → Video**).

> **Windows testers:** The Windows engine build is cross-compiled via Recoil's official MinGW container and is currently **experimental**. If you hit any issues (blank secondary window, VSync pacing, exclusive fullscreen, or DPI scaling), please open an issue with your `infolog.txt`.

> **AI Disclosure:** AI tools were used to assist with generating the code in this fork; all changes have been reviewed and tested in-game by humans and re-checked with additional LLMs for alignment with BAR's guidelines (`AGENTS.md` / `CONTRIBUTING.md`).

---

# Beyond-All-Reason

![Discord](https://img.shields.io/discord/225695362004811776)

Open source RTS game built on top of the Recoil RTS Engine

## Where to download

https://www.beyondallreason.info/download

## How to play

https://www.beyondallreason.info/guides

## Development Quick Start

Beyond All Reason (BAR), consists of 2 primary components, the lobby (Chobby - https://github.com/beyond-all-reason/BYAR-Chobby) and the game code itself (this repository).

The game runs on top of the Recoil engine <https://github.com/beyond-all-reason/RecoilEngine>.

In order to develop the game (this repository) you first need a working install of the lobby/launcher. There are 2 ways to do this:

1. [Download the full BAR application](https://www.beyondallreason.info/download#How-To-Install) from the website and run it. This is probably what you will have done if you have previously installed and played the game.

2. OR if you want to develop the lobby client, follow [the guide in the Chobby README](https://github.com/beyond-all-reason/BYAR-Chobby#developing-the-lobby). First download a [release of Chobby](https://github.com/beyond-all-reason/BYAR-Chobby/releases) and then launch Chobby, this will automatically download and install the engine and other dependencies.

Once you have a working install of BAR you need a local development copy of the game code to work with. This code will live in the BAR install directory.

1. To find the BAR install directory simply open the launcher (not full game) and click the "Open install directory" button. This is one of the 3 buttons (`Toggle log` and `Upload log` are the other 2). For Windows installs this might be your user's `AppData/Local/Programs/Beyond-All-Reason/data` directory, for Linux it might be your user's `.local/state/Beyond All Reason/` directory.

2. In the BAR install directory create the empty file `devmode.txt`. E.g: `AppData/Local/Programs/Beyond-All-Reason/data/devmode.txt` or `.local/state/Beyond All Reason/devmode.txt`.

3. In the BAR install directory (inside the `data` folder on Windows) in the `games` sub-directory (create `games` if it doesn't exist) clone the code for this repository into a directory with a name ending in `.sdd`. For example:

```
git clone --recurse-submodules https://github.com/beyond-all-reason/Beyond-All-Reason.git BAR.sdd
```

Ensure that you have the correct path by looking for the file `Beyond-All-Reason/data/games/BAR.sdd/modinfo.lua` on Windows, or `.local/state/Beyond All Reason/games/BAR.sdd/modinfo.lua` on Linux.

4. Now you have the game code launch the full game from the launcher as normal. Then go to `Settings > Developer > Singleplayer` and select `Beyond All Reason Dev`.

5. Now you can launch a match normally through the game UI. This match will use the development copy of the Lua code in the `BAR.sdd` directory you cloned in step 3.

6. If developing Chobby also clone the code into the `games` directory. Follow the guide in the [Chobby README](https://github.com/beyond-all-reason/BYAR-Chobby#developing-the-lobby).

7. (Optional, Advanced) If you want to run automated integration tests, see the [testing documentation](tools/headless_testing/README.md)

More on the `.sdd` directory to run raw LUA and the structure expected by Spring Engine is [documented here](https://springrts.com/wiki/Gamedev:Structure).

---

## Automated Testing

### Prereqs

**Lua 5.1**

_debian/linux_

```zsh
sudo apt install -y lua5.1
```

_windows_ (MSYS2 UCRT64)

```zsh
pacman -S --needed mingw-w64-ucrt-x86_64-lua51
```

_macOS_

```zsh
brew install lua@5.1
```

**Lux Package Manager**
Follow the [Lux Getting Started Guide](https://lux.lumen-labs.org/tutorial/getting-started/).

Or follow the Cargo instructions to manually build [on the Lux Github](https://github.com/lumen-oss/lux?tab=readme-ov-file#wrench-building-from-source)

### Install Project Packages

From the repo root (where `lux.toml` lives):

```zsh
lux --max-jobs=2 update
```
Note: in my testing `--max-jobs` was super specific to my machine and anything above that number would sometimes cause deadlocks.


### Running Tests

Run the full suite (via [Busted](https://lunarmodules.github.io/busted/)):

```zsh
# preferred for predictable CLI behavior
busted
```

Filter by tag:

```zsh
busted -t focus
```

Optionally, run through Lux’s wrapper:

```zsh
lx test
# run the emmylua type check
lx check
# or to drop into a shell so you can run `busted` manually
lx shell --test
busted
8 successes / 0 failures / 0 errors / 0 pending : 0.246881 seconds
```

See Lux [Guides](https://lux.lumen-labs.org/guides/formatting-linting) for more information.

Inspect objects inline while debugging:

```lua
print(VFS.Include("inspect.lua")(someObject))
```

### VS Code Test Switcher (optional)

This handy plugin lets you switch between the test and the code-being-tested just by tapping `Cmd+Shift+Y`.

VSCode Plugin: https://marketplace.visualstudio.com/items?itemName=bmalehorn.test-switcher

Then open **User Settings (JSON)** and add:

```json
"test-switcher.rules": [
    {
        "pattern": "spec/(.*)_spec\\.lua",
        "replacement": "$1.lua"
    },
    {
        "pattern": "spec/builder_specs/(.*)_spec\\.lua",
        "replacement": "spec/builders/$1.lua"
    },
    {
        "pattern": "spec/builders/(.*)\\.lua",
        "replacement": "spec/builder_specs/$1_spec.lua"
    },
    {
        "pattern": "(luarules|common|luaui|gamedata)/(.*)\\.lua",
        "replacement": "spec/$1/$2_spec.lua"
    }
],
```

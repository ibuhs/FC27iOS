<div align="center">

<img src="assets/banner.svg" alt="FC27iOS: EA SPORTS FC 27, native on iPhone at 60 FPS" width="100%">

<br>

[![Discord](https://img.shields.io/badge/Discord-join%20us-5865F2?logo=discord&logoColor=white)](https://discord.gg/Y5zKSrMETU)
![Platform](https://img.shields.io/badge/platform-iOS%2027.2-black?logo=apple)
![CPU](https://img.shields.io/badge/CPU-native%20ARM64-blue)
![Graphics](https://img.shields.io/badge/graphics-Metal%204-orange)
![Frame rate](https://img.shields.io/badge/iPhone%20Duo-60%20FPS-brightgreen)
![Version](https://img.shields.io/badge/game-1.8c-00f36d)

**The Nintendo Switch version of EA SPORTS FC 27, as a native iPhone app.**<br>
Twice the console's frame rate, players in one piece, and no emulated CPU.

[Build it](docs/BUILDING.md) · [How every bug was fixed](docs/FIXES.md) · [Discord](https://discord.gg/Y5zKSrMETU) · [FC 24](https://github.com/ibuhs/FC24iOS) · [More native iOS ports](https://github.com/ibuhs/NativeiOSPorts)

</div>

---

The Switch and the iPhone both run ARM64. [NX 18](https://github.com/kencalx/NX18) uses that: it rewrites the few instructions iOS refuses, stands in for the console's system, and draws the game with Metal. It already had a profile for FC 27, tested on a Mac with a newer update. This repository brings update **1.8c** to 60 FPS on the iPhone and fixes a fault that took players apart in menus and cutscenes.

> [!IMPORTANT]
> **Bring your own copy of the game.** There is no game code, art, sound or key in this repository. You build the app on your Mac from the game and update you dumped from your own console. Don't share the app you build: it contains your copy of the game.

## At a glance

| | |
| --- | --- |
| 🎮 **Frame rate** | 60 FPS in menus, scenes and matches. The Switch runs the game at 30 |
| ⏱️ **Game speed** | Correct: the match clock was checked against a real one |
| 🧍 **Players** | Whole in the match preview, walk-out and pause menu. [What went wrong](docs/FIXES.md#1-players-came-apart) |
| ✨ **Shaders** | All 7,873 are translated to Metal on your Mac, before the app is made |
| 🕹️ **Controls** | Game controllers, and NX 18's touch controls |
| 💾 **Memory** | 3.7 GB at most on the iPhone in the sessions below |

## Performance

Measured on an iPhone Duo:

| Session | Average | Heat |
| --- | --- | --- |
| 2 min 51 s of menus, loading and a match¹ | **58.9 FPS**, 154 of 170 seconds at 59.5 or more | Slightly warm |
| 6 min 11 s of menus and a match, started on a hot phone | **30.0 FPS**, held there by the engine | Hot throughout |

¹ With the build before the player fix, which changes 162 shaders and nothing else.

On a Mac with an M5 Max, a scripted match played to its 35th minute ran for 435 seconds at an average of **59.99 FPS**.

When the phone is **hot**, the engine holds a steady 30 FPS until it has cooled down, then returns to 60 by itself.

## What was fixed

| | Problem | Cause | Patch |
| --- | --- | --- | --- |
| 1 | Players without head, arms and legs, or stretched across the whole picture | The shader translator read each player's bone settings from the wrong address | [0002](patches/0002-lost-player-parts.patch), [0003](patches/0003-rebuilt-translator.patch) |
| 2 | 30 FPS | A limit inside the game that moved in this update | [0004](patches/0004-sixty-fps-1.8c.patch) |
| 3 | Wrong blending in a match | Twelve shaders Metal has to know about in advance | [0005](patches/0005-fc27-1.8c-profile.patch) |

Each one is written up with its symptom, cause and test in **[docs/FIXES.md](docs/FIXES.md)**.

### The players, in short

In the match preview, one of the two players often had no head, arms or legs. The missing parts stood in the middle of the stage. In cutscenes and behind the pause menu they were so stretched that they covered the pitch. Each launch picked another victim.

The game moves every player with a table of bones. Before the shader reads the bones, it looks up one setting in the row of that player. Rows are 16 bytes long, so it multiplies the row number by 16. The translator mistook that step for something else and **dropped the multiplication**. The shader then read some other player's data as the setting, and chance decided who fell apart.

| Match preview on a Mac | Before | After |
| --- | --- | --- |
| Launches with a broken player | 13 of 14 | **0 of 7** |
| Shaders changed by the fix | | 162 of 7,873 |

The fault is in the translator and not in the game, so the patch can help other NX 18 games whose characters lose parts or stretch.

## Getting started

**You need**

- an Apple silicon Mac on macOS 27.2 or later, with Xcode 27.2 or 27.3, [Homebrew](https://brew.sh) and Python 3.12 or later
- an iPhone 18 or later or an iPhone Duo, on iOS 27.2 or later (tested on the Duo)
- your own dump of the game, its **1.8c** update, and your console's `prod.keys`
- about 140 GB free on the Mac besides the game files, and 35 GB on the phone

```sh
brew install xcodegen zstd spirv-tools
git clone https://github.com/ibuhs/FC27iOS.git
cd FC27iOS

# get NX 18 and apply the patches
tools/setup.sh

# build local/EaSportsFc27.ipa
tools/build.sh ~/Games/FC27 ~/Games/prod.keys
```

Then sign and install it with your own Apple account. **[The build guide](docs/BUILDING.md)** has every step, the two entitlements the app needs, and what to do when something goes wrong.

## How it works

```mermaid
flowchart LR
  subgraph Mac["On your Mac"]
    A["Your game + 1.8c update"] --> B["Rewriter<br/>replaces what iOS refuses"]
    A --> C["Shader translator<br/>7,873 shaders to Metal"]
    B --> D["Signed app"]
    C --> D
  end
  subgraph Phone["On your iPhone"]
    D --> E["The game's own ARM64 code"]
    E --> F["System stand-in<br/>files, users, sound, input"]
    E --> G["NVN graphics on Metal 4"]
  end
```

| Part | Approach |
| --- | --- |
| **CPU** | The game's own machine code, run directly. Nothing is emulated and no JIT is needed |
| **GPU** | The Switch's NVN graphics calls are carried out with Metal; shaders are translated ahead of time |
| **System** | Reimplemented by NX 18: files, accounts, sound, input, fonts |
| **Frame rate** | The engine's simulation and its frame regulator both run at 60 instead of 30 |

## Status

| Works | Not tested yet |
| --- | --- |
| Title, menus, team setup | A match through to full time |
| Match preview, walk-out, line-ups, pause menu | Career modes |
| Classic Match, crowd, commentary, music | A second controller |
| Saves | Online modes such as Ultimate Team, which need EA's servers |

## In this repository

| Path | What it is |
| --- | --- |
| [patches/](patches) | Five patches for NX 18, one per topic, applied in order |
| [tools/](tools) | `setup.sh`, `build.sh`, `sign.sh` and `test.sh` |
| [docs/BUILDING.md](docs/BUILDING.md) | From a new Mac to the pitch |
| [docs/FIXES.md](docs/FIXES.md) | Every problem, its cause, its fix and how it was checked |
| `nx18/`, `local/` | The engine and your private builds. Ignored by git |

## Community

Questions, builds and other ports: **[join the Discord](https://discord.gg/Y5zKSrMETU)**. Found a bug? Open an issue with your device, what you did, and the log from the in-game menu › **Share log**.

## Credits

- **[NX 18](https://github.com/kencalx/NX18)** by kencalx and contributors: the engine this port runs on, and the first FC 27 profile.
- **[NXNative](https://github.com/seedds/nxnative)** by seedds and contributors: the project NX 18 is built on.
- **[Ryujinx](https://git.ryujinx.app)** and its contributors: the shader library inside NX 18's translator.

## License

The patches change NX 18, which is under the MIT License. They are offered under the same terms, and its [notice](third-party/NX18-LICENSE) is included. The translator in patch 0003 contains Ryujinx's shader library, also under the MIT License; NX 18's `THIRD-PARTY-NOTICES.txt` beside it has the notices.

EA SPORTS FC 27 belongs to Electronic Arts and its licensors. This is an unofficial fan project. It is not affiliated with or endorsed by EA, Nintendo, Apple or any club, league or player.

# Building FC27iOS

From your own game files to an app on your iPhone. On an M5 Max the first build took 17.5 minutes: 3 for reading the game files, 6.5 for rewriting the game's code, 4 for the shaders, and the rest for the app. A later build reuses the first two steps. A Mac with fewer cores takes longer.

## What you need

| | |
| --- | --- |
| **Mac** | Apple silicon, macOS 27.2 or later, about 140 GB free besides the game files |
| **Xcode** | 27.2 or 27.3, with its iOS platform (Xcode › Settings › Components) |
| **Tools** | [Homebrew](https://brew.sh), Python 3.12 or later |
| **iPhone** | iPhone 18 or later or iPhone Duo, iOS 27.2 or later, about 35 GB free, Developer Mode on |
| **Game** | EA SPORTS FC 27 for Switch, title ID `0100C49025D3E000`, from your own console |
| **Update** | Version **1.8c** (`v262144`). The profile, shader list and frame rate fix are for this version |
| **Keys** | `prod.keys` from your own console |

`.xci` and `.nsp` files both work. Put the game and its update in one folder with nothing else in it.

## 1. Get the tools

```sh
sudo xcode-select -s /Applications/Xcode.app
xcodebuild -downloadComponent MetalToolchain
brew install xcodegen zstd spirv-tools

git clone https://github.com/ibuhs/FC27iOS.git
cd FC27iOS
tools/setup.sh
```

`setup.sh` downloads NX 18 into `nx18/` at commit `7037a21b`, applies the five patches, and makes a Python environment inside that folder. If your `python3` is older than 3.12, name a newer one: `PYTHON=/opt/homebrew/bin/python3 tools/setup.sh`.

`tools/test.sh` runs the engine tests for this port's changes. They run small made-up shaders on the Mac's GPU. It needs no game files and takes about 15 seconds.

## 2. Build

```sh
tools/build.sh ~/Games/FC27 ~/Games/prod.keys
```

The result is `local/EaSportsFc27.ipa`, about 30 GB and not signed. A later build reuses the unpacked game and the shaders.

For an iPad with an M3 or later, add `ipad` at the end. That build has not been tested with this game.

## 3. Sign and install

The app needs two entitlements, because a match uses more memory and address space than iOS gives an app by default:

- **Increased Memory Limit**
- **Extended Virtual Addressing**

With a paid Apple Developer account, make an App ID with both, then a development profile for it and your phone:

```sh
IDENTITY="Apple Development: Your Name" \
PROFILE=~/Downloads/fc27.mobileprovision \
BUNDLE_ID=com.example.fc27 \
DEVICE=<id from: xcrun devicectl list devices> \
tools/sign.sh
```

Leave `DEVICE` out to sign without installing. Over Wi-Fi the install took about 27 minutes; a cable is faster. **Keep the phone unlocked** until it is done: large installs over Wi-Fi broke off after about five minutes on a locked phone. Delete `local/signed` afterwards to get the space back.

With AltStore, SideStore or another sideloading tool, use the IPA as it is and see NX 18's notes on the [Increased Memory Limit](https://github.com/kencalx/NX18#increased-memory-limit).

## 4. Play

The first launch prepares the graphics and takes longer. Then press A at the title and go through the offline notice. **Kick Off** is in the main menu.

## Testing on a Mac

```sh
tools/build.sh ~/Games/FC27 ~/Games/prod.keys mac
```

It prints the command that starts the game in a window. Put `DM_ALIAS_SIZE=0x150000000` in front of it. With the Mac's larger default, the game's memory can land where its own allocator can't look it up, and the game can crash. The iPhone isn't affected.

Don't run the Mac version while an iPhone build of the game is going: they share the shader cache.

## When something goes wrong

| What you see | What to do |
| --- | --- |
| `setup.sh` stops at a patch | Delete the `nx18` folder and run it again. The patches fit commit `7037a21b` only |
| The build stops and names the Metal compiler | Select Xcode 27.2 or 27.3 with `xcode-select`, and install the Metal toolchain (step 1) |
| iOS closes the game in a match | An entitlement is missing. In the log, `room to the memory limit` should be close to 8 GB |
| 30 FPS after launch | The phone is hot. It returns to 60 by itself after about half a minute back at normal temperature |
| Players without heads or limbs, or stretched surfaces | The shaders were translated without patches 0002 and 0003. Delete `nx18`, run `tools/setup.sh`, then build again |
| `No space left on device` while signing | Unpacking needs about 33 GB beside the IPA. Delete `local/signed` from an earlier try |

Still stuck? **[Ask on Discord](https://discord.gg/Y5zKSrMETU)**.

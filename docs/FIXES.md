# How FC 27 was brought to the iPhone

What went wrong, why, what fixed it, and how that was checked. The fixes are in [patches/](../patches), made against [NX 18](https://github.com/kencalx/NX18) commit `7037a21b`.

| | |
| --- | --- |
| Game | EA SPORTS FC 27, `0100C49025D3E000`, update 1.8c (`v262144`) |
| Engine | Frostbite 2025.1.2, with its NVN renderer in a module loaded at run time |
| Starting point | NX 18 has a profile for this game, made on a Mac with update 1.8d (`v393216`). For 1.8c the build derives one from it, with this version's own shaders |

**Contents:** [1 Players](#1-players-came-apart) · [2 Frame rate](#2-from-30-to-60-fps) · [3 Blending](#3-wrong-blending) · [4 Xcode](#4-building-nx-18-with-a-current-xcode)

## 1. Players came apart

- **Symptom:** in the match preview one of the two players had no head, arms or legs, while kit, boots and wristband were in place. The missing parts stood in the middle of the stage, moving with the animation. In the pre-match scenes and behind the pause menu, huge skin-coloured surfaces covered the picture. It was a different player from launch to launch, the same one for a whole scene, and the log had no error. It happened on the iPhone and on the Mac.
- **Where it was:** one frame was saved exactly as the game had recorded it, with every buffer its shaders read. Bones, body meshes, face shapes and the list of players were all correct, even for the broken player. So the data was right and a shader had to be reading it wrong.
- **Cause:** FC 27 keeps the bones of everyone on screen in one buffer of 16-byte rows. Two compute shaders move the skin, the heads, arms and legs. They first read a word of flags from the player's first row, which says whether the bones of the previous frame lie between that row and the current bones:

  ```
  address of the flags = start of the buffer + (row << 4)
  ```

  When NX 18 translates a shader, it traces such an address back to the buffer it belongs to. One kind of address, the handle of a bindless constant buffer, also looks like "a word, shifted left by 4", and there the shift has to be taken off. The translator did that to **both** halves of the sum. The start of the buffer was still found, but the row number lost its `<< 4`. For row 6837 the shader read byte 6,837 instead of byte 109,392.

  What lies there is part of another object's bone matrix. Read as flags, it sometimes happened to mean the right thing. When it didn't, the skin was attached to the wrong bones.

- **Fix:** only the half that is the start of the buffer is treated as a handle. The other one is an offset and keeps its shift (`FindUniqueBaseAddressCb` in `GlobalToStorage.cs`).
- **Effect:** 162 of the game's 7,873 shaders change, exactly the ones a search for the pattern had found.
- **Checked by:**
  - `test_row_offset_from_constant_buffer`, a small shader with the same address. It fails with the old translator and passes with the new one.
  - The match preview on the Mac: a broken player in 13 of 14 launches before, in none of 7 after. The walk-out, the line-ups and the pause menu are right as well.
  - The game on the iPhone.
- **How to recognise it in another game:** characters lose the same parts, which stand elsewhere or stretch, in a different character each time, with nothing red in the log.
- **Patches:** [0002](../patches/0002-lost-player-parts.patch) has the source, the test and the notes. [0003](../patches/0003-rebuilt-translator.patch) is the translator built from it. NX 18 keeps this program ready-made in its repository so that nobody needs .NET to build a game. To build it yourself instead, install Microsoft's .NET 10 SDK and follow the note at the top of `dm/tools/native_tools.sh`.

**What it was not.** Switched off one after another without any change: GPU barriers, the ordering of compute work, the conversion of vertex data, the memory of render targets, and 60 FPS itself.

## 2. From 30 to 60 FPS

- **Symptom:** 30 FPS, even with `fps_target 60` in the profile.
- **Cause:** two settings of the engine hold it there. NX 18 finds the simulation rate by its name. The frame regulator is a fixed address for each version of the game, and the known one is for 1.8d.
- **Fix:** a row for 1.8c in `hle_fpslock.c`: the object is at `[main+0xda19e38]`.
- **For another update:** search `main` for `fmov v1.2d, #30.0` followed by `stur q1, [x9, #8]`. There is one hit, and the `adrp` and `ldr x9` before it give the address.
- **Checked by:** the match clock. With six-minute halves it must run 7.5 times as fast as a real one. It went from 01:57 to 03:53 in 15.5 seconds, which is right: the game is smoother, not faster.
- **Patch:** [0004](../patches/0004-sixty-fps-1.8c.patch)

## 3. Wrong blending

- **Symptom:** `shader … writes output 1 … no dual-source entry point` in the log during a match.
- **Cause:** some pixel shaders blend with their second output, which Metal needs to know when the shader is compiled.
- **Fix:** twelve more are listed in `dual_want.tsv`. To find more, play with `DM_NVN_DUAL_WANT=1`.
- **Along with it:** 119 pipelines (shader pairs with their settings) recorded on the Mac are added to the list the app builds in the background at launch, so that they cause no pause in play.
- **Patch:** [0005](../patches/0005-fc27-1.8c-profile.patch)

## 4. Building NX 18 with a current Xcode

[Patch 0001](../patches/0001-mac-host-swift-plugins.patch) is not about the game. Without it the Mac program that checks the build fails with `SwiftUIMacros plugin not found` on current Xcode versions.

## Voices

FC 24 needed [a fix for hissing voices](https://github.com/ibuhs/FC24iOS/blob/main/docs/FIXES.md#9-hissing-voices-in-a-match). FC 27 does not: its `main` module doesn't export the voice decoder's tables, so the two decoders can't be mixed up. The commentary was checked the same way and is clean.

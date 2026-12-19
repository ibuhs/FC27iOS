#!/bin/bash
# The engine tests that cover this port's changes: the shader translator on small made-up shaders, compiled and run on the Mac's GPU, and the game profile. No game files needed.
set -euo pipefail
command -v spirv-val >/dev/null || { echo "missing: spirv-val (brew install spirv-tools)"; exit 1; }
cd "$(dirname "$0")/../nx18"
DMSH_TEST_XLATE="$PWD/dm/gfx/tools/dmsh_xlate_bin/dmsh_xlate" DMSH_TEST_METAL=1 DMSH_TEST_GPU=1 .venv/bin/python -m unittest dm/tools/tests/test_global_memory.py
.venv/bin/python dm/gfx/tools/tool_lock.py --check-tools && echo "translator matches its source"
.venv/bin/python -m unittest dm/tools/tests/test_game_profile.py

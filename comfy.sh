#!/bin/sh

# Directory containing this script (and the venv)
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
VENV="$SCRIPT_DIR/venv"

# Create the virtual environment if it doesn't already exist
if [ ! -d "$VENV" ]; then
    python3 -m venv "$VENV" || exit 1
fi

# Activate the venv. Use POSIX "." (not bash-only "source") so this works
# under /bin/sh, which is dash on this system.
. "$VENV/bin/activate" || exit 1

# Make sure nothing from the system or user site-packages leaks in.
# The "unexpected keyword argument 'simple_vram_headroom'" error was caused
# by the old comfy-aimdo 0.4.8 in ~/.local being imported instead of the
# venv's comfy-aimdo 0.6.0.
unset PYTHONPATH PYTHONHOME
export PYTHONNOUSERSITE=1
export VIRTUAL_ENV="$VENV"
export PATH="$VENV/bin:$PATH"

# Always call the venv interpreter explicitly, even if activation failed.
PY="$VENV/bin/python"

# Install PyTorch with ROCm
"$PY" -m pip install --pre torch torchvision torchaudio --index-url https://rocm.nightlies.amd.com/v2/gfx110X-all/ || exit 1

# Navigate to ComfyUI directory
if [ -d "$HOME/ComfyUI" ]; then
    cd "$HOME/ComfyUI" || exit 1
else
    echo "Error: ComfyUI directory not found at $HOME/ComfyUI"
    exit 1
fi

# Install requirements (pins comfy-aimdo==0.6.0 into the venv)
"$PY" -m pip install -r requirements.txt || exit 1

# Launch ComfyUI using the venv interpreter. This is the key part: running
# it here means ComfyUI runs with the venv active, so it loads the correct
# comfy-aimdo 0.6.0 instead of the stale system/user copy.
exec "$PY" main.py "$@"

#!/usr/bin/env bash
# run.sh — run the OpenWPM demo crawl from inside a WSL2/Ubuntu shell.
#
# Prereq (one-time): the OpenWPM conda env must already exist. See README.md
# (Phase B "Install OpenWPM inside Ubuntu"). After that, just:
#
#     cd /mnt/c/Users/skander/OneDrive/Desktop/workspace/openwpm_study
#     bash run.sh
#
# Or, if you copied this folder into your WSL home for faster I/O:
#
#     cd ~/openwpm_study && bash run.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Make conda's `activate` available in non-interactive shells.
if [ -f "$HOME/miniconda3/etc/profile.d/conda.sh" ]; then
    # shellcheck disable=SC1091
    source "$HOME/miniconda3/etc/profile.d/conda.sh"
elif [ -f "/opt/conda/etc/profile.d/conda.sh" ]; then
    # shellcheck disable=SC1091
    source "/opt/conda/etc/profile.d/conda.sh"
elif command -v conda >/dev/null 2>&1; then
    # shellcheck disable=SC1091
    eval "$(conda shell.bash hook)"
else
    echo "[run.sh] conda not found. Did you run OpenWPM/install.sh? See README.md." >&2
    exit 1
fi

if ! conda env list | awk '{print $1}' | grep -qx 'openwpm'; then
    echo "[run.sh] conda env 'openwpm' not found. Did you run OpenWPM/install.sh?" >&2
    exit 1
fi

mkdir -p data
export OPENWPM_STUDY_DIR="$SCRIPT_DIR"
# OpenWPM's repo isn't a pip-installable package (multiple top-level dirs),
# so we put its source on PYTHONPATH instead. Override OPENWPM_SRC if you
# cloned it somewhere other than ~/OpenWPM.
export OPENWPM_SRC="${OPENWPM_SRC:-$HOME/OpenWPM}"
export PYTHONPATH="$OPENWPM_SRC${PYTHONPATH:+:$PYTHONPATH}"

if [ ! -d "$OPENWPM_SRC/openwpm" ]; then
    echo "[run.sh] OpenWPM source not found at $OPENWPM_SRC. Set OPENWPM_SRC or clone it." >&2
    exit 1
fi

echo "[run.sh] Running crawl/demo_crawl.py with"
echo "[run.sh]   OPENWPM_STUDY_DIR=$OPENWPM_STUDY_DIR"
echo "[run.sh]   PYTHONPATH=$PYTHONPATH"
# `conda run` is more reliable than `conda activate` inside scripts: it works
# even when the parent shell never sourced conda.sh interactively.
conda run -n openwpm --no-capture-output python crawl/demo_crawl.py

echo "[run.sh] Done. See $SCRIPT_DIR/data/ for results."

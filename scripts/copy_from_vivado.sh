#!/usr/bin/env bash
# Copies the sources from your Vivado project into this repository layout.
# Usage:  bash scripts/copy_from_vivado.sh ["/path/to/soc-baseline.srcs"]
set -e
SRC="${1:-/home/felix/Documents/Xilinx project/soc-baseline/soc-baseline.srcs}"
REPO="$(cd "$(dirname "$0")/.." && pwd)"

mkdir -p "$REPO"/rtl "$REPO"/tb "$REPO"/constraints
cp -v "$SRC"/sources_1/new/*.v  "$REPO"/rtl/
cp -v "$SRC"/sim_1/new/*.v      "$REPO"/tb/
cp -v "$SRC"/constrs_1/new/*.xdc "$REPO"/constraints/

# Vivado saved some console commands into the constraints file; remove them.
sed -i '/reset_switching_activity/d' "$REPO"/constraints/clk.xdc

echo
echo "Copied. Now check the folders before committing:"
ls "$REPO"/rtl "$REPO"/tb "$REPO"/constraints

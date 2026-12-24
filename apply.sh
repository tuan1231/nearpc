#!/usr/bin/env bash
# Applies the NearPC changes to a RustDesk checkout. Run from the RustDesk root.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
git -c core.autocrlf=false apply --ignore-whitespace --whitespace=nowarn "$here/patches/app.patch"
git -C libs/hbb_common -c core.autocrlf=false apply --ignore-whitespace --whitespace=nowarn "$here/patches/hbb_common.patch"
cp -R "$here/overlay/." .
echo "NearPC changes applied"

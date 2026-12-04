#!/bin/bash
# Usage: package-addons.sh PREFIX OUTDIR ADDON_ID...
# Zips each installed add-on after checking it holds a 32-bit ARM library.
set -euo pipefail
prefix=$1
out=$2
shift 2
mkdir -p "$out"

for id in "$@"; do
  # webOS add-ons install under PREFIX/addons
  xml=$(find "$prefix/addons" -path "*/$id/addon.xml" -print -quit)
  if [ -z "$xml" ]; then
    echo "ERROR: $id was not installed; check the add-on build output above" >&2
    exit 1
  fi
  dir=$(dirname "$xml")

  lib=$(find "$dir" -name '*.so*' -type f -print -quit)
  if [ -z "$lib" ] || ! file -b "$lib" | grep -q 'ELF 32-bit.*ARM'; then
    echo "ERROR: $id has no 32-bit ARM .so" >&2
    exit 1
  fi

  version=$(python3 -c 'import sys, xml.etree.ElementTree as E; print(E.parse(sys.argv[1]).getroot().get("version"))' "$xml")
  # Kodi expects the add-on folder at the top level of the zip.
  (cd "$(dirname "$dir")" && zip -qr "$out/$id-$version.zip" "$id")
  echo "Packaged $id-$version.zip"
done

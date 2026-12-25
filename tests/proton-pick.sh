#!/usr/bin/env bash
set -euo pipefail

SCRIPT="$(cd "$(dirname "$0")/.." && pwd)/rocksmith-pipeasio-setup.sh"
CUT='^purge_proton_copies() {'
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT

grep -q "$CUT" "$SCRIPT" || { echo "could not find where Proton detection ends in $SCRIPT" >&2; exit 1; }
sed "/$CUT/,\$d" "$SCRIPT" > "$TMP/detect.sh"
echo 'echo "picked: $PROTON"' >> "$TMP/detect.sh"

ok=0 bad=0 n=0

steam() {
  n=$((n+1)); H="$TMP/$n"; ROOT="$H/.steam/root"; LIB="$H/${1:-games}"
  TOOLS="$ROOT/compatibilitytools.d"; COMMON="$LIB/steamapps/common"
  mkdir -p "$ROOT/steamapps/common" "$TOOLS" "$COMMON/Rocksmith2014" "$LIB/steamapps/compatdata/221680/pfx"
  printf '"path" "%s"\n' "$LIB" > "$ROOT/steamapps/libraryfolders.vdf"
  printf '"installdir" "Rocksmith2014"\n' > "$LIB/steamapps/appmanifest_221680.acf"
}

proton() {
  local kind=$1 stamp=$2 d=$3 dll=SetupDiGetDeviceInterfaceAlias unix=lib/wine/x86_64-unix
  mkdir -p "$d/bin" "$d/lib/wine"
  printf '#!/bin/sh\n' > "$d/bin/wine"; chmod +x "$d/bin/wine"
  echo "$stamp build" > "${d%/*}/version"
  case "$kind" in
    pre-wow64) return ;;
    stub)      dll=__wine_stub_SetupDiGetDeviceInterfaceAlias ;;
    split)     unix=lib64/wine/x86_64-unix ;;
    no-unix)   unix=lib/wine ;;
  esac
  mkdir -p "$d/$unix" "$d/lib/wine/x86_64-windows" "$d/lib/wine/i386-windows"
  printf 'MZ\0%s\0' "$dll" > "$d/lib/wine/i386-windows/setupapi.dll"
}

expect() {
  local name=$1 want="$2 | $3" out got warn=""
  out=$(HOME="$H" PROTON="${4:-}" bash "$TMP/detect.sh" 2>&1) || true
  got=$(sed -nE 's#^picked: .*/([^/]+)/[^/]+$#\1#p; s/^!! ([^.]*Proton found|Couldn.t map).*/stops: \1/p' <<<"$out")
  [[ "$out" == *"WARNING: found no GE-Proton"* ]] && warn+="no-ge "
  [[ "$out" == *"WARNING: Rocksmith can crash"* ]] && warn+="crash "
  got="${got:-stops with no message} | ${warn:-quiet }"
  if [ "${got% }" = "$want" ]; then
    ok=$((ok+1)); printf 'ok    %s\n' "$name"
  else
    bad=$((bad+1)); printf 'FAIL  %s\n      want: %s\n      got:  %s\n' "$name" "$want" "${got% }"
  fi
}

steam
proton good 1797275376 "$TOOLS/GE-Proton11-19/files"
expect "one good GE build" "GE-Proton11-19" "quiet"

steam
proton good 1797275376 "$TOOLS/GE-Proton11-19/files"
proton good 1786425000 "$TOOLS/Proton-GE Latest/files"
expect "newest GE by build timestamp, not by name" "GE-Proton11-19" "quiet"

steam
proton good unknown "$TOOLS/GE-Proton9-1/files"
proton good unknown "$TOOLS/GE-Proton10-1/files"
expect "no timestamps, newest by version sort" "GE-Proton10-1" "quiet"

steam
proton good 1786425000 "$TOOLS/GE-Proton11-4/files"
proton good 1797300000 "$TOOLS/proton-cachyos-11.0-20261204-slr/files"
expect "newer CachyOS beats GE" "proton-cachyos-11.0-20261204-slr" "quiet"

steam
proton good 1786425000 "$TOOLS/GE-Proton11-4/files"
proton good 1800000000 "$COMMON/Proton 12.0/files"
expect "GE beats a newer Valve build" "GE-Proton11-4" "quiet"

steam
proton good 1786425000 "$TOOLS/GE-Proton11-4/files"
proton stub 1797300000 "$TOOLS/GE-Proton11-99/files"
expect "older GE beats a newer one that can crash" "GE-Proton11-4" "quiet"

steam
proton stub 1753427887 "$TOOLS/GE-Proton11-3/files"
expect "only a GE that can crash" "GE-Proton11-3" "crash"

steam
proton stub 1753427887 "$TOOLS/GE-Proton11-3/files"
proton stub 1796831738 "$COMMON/Proton - Experimental/files"
expect "everything can crash, GE still preferred" "GE-Proton11-3" "crash"

steam
proton stub 1796831738 "$COMMON/Proton - Experimental/files"
expect "only a Valve build that can crash" "Proton - Experimental" "no-ge crash"

steam
proton stub 1753427887 "$TOOLS/GE-Proton11-3/files"
proton good 1800000000 "$COMMON/Proton 12.0/files"
expect "good Valve build beats a GE that can crash" "Proton 12.0" "no-ge"

steam
proton stub 1753427887 "$TOOLS/GE-Proton11-3/files"
proton pre-wow64 1600000000 "$COMMON/Proton 5.0/dist"
expect "old Proton without 32-bit DLLs is never picked" "GE-Proton11-3" "crash"

steam "my games"
proton good 1797275376 "$TOOLS/Proton-GE Latest/files"
expect "library path with a space" "Proton-GE Latest" "quiet"

steam cachyos-games
proton good 1800000000 "$COMMON/Proton 12.0/files"
expect "library path with cachyos does not make Valve a CachyOS build" "Proton 12.0" "no-ge"

steam cachyos-games
proton good 1800000000 "$COMMON/Proton 12.0/files"
proton good 1797275376 "$TOOLS/GE-Proton11-19/files"
expect "library path with cachyos, GE still wins" "GE-Proton11-19" "quiet"

steam
proton split 1797275376 "$TOOLS/GE-Proton11-19/files"
expect "Wine folders split between lib and lib64" "GE-Proton11-19" "quiet"

steam
proton good 1797275376 "$TOOLS/GE-Proton11-19/files"
proton good 1 "$H/custom/files"
expect "PROTON set by hand wins" "custom" "quiet" "$H/custom/files"

steam
expect "no Proton at all" "stops: No usable Proton found" "quiet"

steam
proton pre-wow64 1600000000 "$COMMON/Proton 5.0/dist"
expect "only an old Proton" "stops: No usable Proton found" "quiet"

steam
proton no-unix 1797275376 "$TOOLS/GE-Proton11-19/files"
expect "GE missing its unix folder" "stops: Couldn't map" "quiet"

steam
proton pre-wow64 1 "$H/custom/files"
expect "PROTON set by hand to an old build" "stops: Couldn't map" "quiet" "$H/custom/files"

echo "$ok ok, $bad failed"
[ "$bad" -eq 0 ]

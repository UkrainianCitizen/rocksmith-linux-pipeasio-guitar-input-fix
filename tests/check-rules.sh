#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
SCRIPT="$ROOT/rocksmith-pipeasio-setup.sh"
README="$ROOT/README.md"
fails=0
fail() { printf 'rule broken: %s\n' "$*" >&2; fails=$((fails+1)); }

[ -f "$SCRIPT" ] || { echo "missing $SCRIPT" >&2; exit 1; }
[ -f "$README" ] || { echo "missing $README" >&2; exit 1; }

cd "$ROOT"
[ "$(git rev-parse --show-toplevel 2>/dev/null)" = "$ROOT" ] || { echo "run this from a git clone of the repo: the file checks need git" >&2; exit 1; }
scrub() { sed -E 's/^[[:space:]]*//; s/[[:space:]]+/ /g'; }

cmake_line=$(sed -n '/^cmake -B build/,/WINE_LIB_ROOT/p' "$SCRIPT" | tr '\n' ' ')
for flag in -DBUILD_WOW64_32=ON -DBUILD_SETTINGS_PANEL=OFF -DBUILD_MANAGER=OFF; do
  [[ "$cmake_line" == *" $flag "* ]] || fail "$flag missing from the cmake configure line"
done

hits=$(git grep --untracked -n -i -E 'setupapi[[:space:]]*=[[:space:]]*b' -- . ':!tests/check-rules.sh' || true)
[ -z "$hits" ] || fail "setupapi=b found: $hits"

grep -Eq '(^|[;&|[:space:]])rm[[:space:]][^#]*Rocksmith\.ini' "$SCRIPT" && fail "setup script removes Rocksmith.ini"

hits=$(git grep --untracked -n -E 'ExclusiveMode[[:space:]]*=[[:space:]]*0' -- . ':!tests/check-rules.sh' || true)
[ -z "$hits" ] || fail "ExclusiveMode=0 found: $hits"

hits=$(git ls-files --cached --others --exclude-standard | grep -iE '\.gfx$' || true)
[ -z "$hits" ] || fail ".gfx file in the repo: $hits"

grep -Eq '^[[:space:]]*set[[:space:]]+-euo[[:space:]]+pipefail[[:space:]]*$' "$SCRIPT" || fail "setup script lacks set -euo pipefail"

grep -Eq '^[[:space:]]*--reapply\)' "$SCRIPT" || fail "--reapply is no longer handled"
grep -Eq '^[[:space:]]*--launch\)' "$SCRIPT" || fail "--launch is no longer handled"

grep -Eq 'api\.github\.com/repos/M0n7y5/pipeasio/releases/latest' "$SCRIPT" || fail "PipeASIO is not resolved through releases/latest"
grep -Eq 'api\.github\.com/repos/mdias/rs_asio/releases/latest' "$SCRIPT" || fail "RS_ASIO is not resolved through releases/latest"
grep -Eq '^[[:space:]]*TAG=\$\(curl' "$SCRIPT" || fail "TAG is not resolved by the script"
clones=$(grep -E 'git[[:space:]]+clone' "$SCRIPT" | grep -i pipeasio || true)
[ -n "$clones" ] || fail "no PipeASIO git clone found"
if [ -n "$clones" ]; then
  while IFS= read -r l; do
    [[ "$(scrub <<<"$l")" == *'--branch "$TAG"'* ]] || fail "PipeASIO clone does not use --branch \"\$TAG\": $l"
  done <<<"$clones"
fi
grep -Eq 'git[[:space:]]+(checkout|switch)' "$SCRIPT" && ! grep -Eq 'git[[:space:]]+(checkout|switch)[[:space:]]+(--detach[[:space:]]+)?"?\$\{?TAG' "$SCRIPT" && fail "a git checkout in the setup script does not use \$TAG"

for f in "$SCRIPT" "$README"; do
  grep -Eq 'inputs[[:space:]]*=[[:space:]]*2([^0-9]|$)' "$f" && fail "literal 'inputs = 2' in ${f#"$ROOT"/}"
done

toc=$(awk '/^## Contents[[:space:]]*$/{t=1;next} /^## /{t=0} t' "$README" | sed -nE 's/^[[:space:]]*[-*][[:space:]]+\[(.*)\]\((#[^)]*)\)[[:space:]]*$/\1 \2/p')
slug() { sed -E 's/.*/\L&/; s/[^[:alnum:] _-]//g; s/ /-/g'; }
heads=$(awk '/^```/{c=!c} !c && /^## /{sub(/^## +/,""); sub(/[[:space:]]+$/,""); print}' "$README" | grep -vx 'Contents' \
  | while IFS= read -r h; do printf '%s #%s\n' "$h" "$(slug <<<"$h")"; done || true)
[ "$toc" = "$heads" ] || fail "README table of contents does not match its ## headings
--- toc
$toc
--- headings
$heads"

[ "$fails" -eq 0 ] || { printf '%d rule(s) broken\n' "$fails" >&2; exit 1; }
echo "all rules hold"

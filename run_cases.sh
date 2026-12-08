#!/bin/sh
# Runs every OpenFOAM case folder in a directory that hasn't finished yet.
#
#   sh run_cases.sh work        # all cores
#   sh run_cases.sh work 4      # 4 cores
#
# Each case folder must contain an Allrun script (cases with system/controlDict.unsteady also run pimpleFoam). Finished cases get a DONE marker (holding the
# run time in seconds), failed ones a FAILED marker; logs stay in the case folder. Uses OpenFOAM
# if installed, otherwise the official opencfd/openfoam-default Docker image.
CASES=$(cd "${1:?usage: sh run_cases.sh CASES_DIR [CORES]}" && pwd)
NP="${2:-$( (nproc 2>/dev/null || sysctl -n hw.ncpu) )}"
IMAGE="${OPENFOAM_IMAGE:-opencfd/openfoam-default:2406}"

INNER='
for f in /usr/lib/openfoam/openfoam*/etc/bashrc /opt/openfoam*/etc/bashrc "$WM_PROJECT_DIR/etc/bashrc"; do
  [ -f "$f" ] && . "$f" > /dev/null 2>&1 && break
done
command -v simpleFoam > /dev/null || { echo "OpenFOAM not found"; exit 1; }
for c in "$CASES"/*/; do
  id=$(basename "$c")
  if [ -f "$c/DONE" ] || [ -f "$c/FAILED" ]; then continue; fi
  start=$(date +%s)
  echo "[$(date +%H:%M)] $id: meshing and solving on $NP cores..."
  ( cd "$c" && rm -f log.* && ./Allrun "$NP" > run.log 2>&1 )
  secs=$(( $(date +%s) - start ))
  if ls "$c"/postProcessing/forceCoeffs/*/coefficient*.dat > /dev/null 2>&1 && grep -q "^End" "$c/log.simpleFoam" 2>/dev/null \
     && { [ ! -f "$c/system/controlDict.unsteady" ] || grep -q "^End" "$c/log.pimpleFoam" 2>/dev/null; }; then
    echo "$secs" > "$c/DONE"; echo "    finished in $((secs/60)) min"
    rm -rf "$c"/processor* "$c"/[1-9]*
  else
    echo "$secs" > "$c/FAILED"; echo "    FAILED after $((secs/60)) min"
  fi
done
'

if command -v simpleFoam > /dev/null 2>&1 || [ -n "$WM_PROJECT_DIR" ]; then
  CASES="$CASES" NP="$NP" sh -c "$INNER"
else
  docker run --rm --entrypoint /bin/bash -v "$CASES":/cases -e CASES=/cases -e NP="$NP" \
    -u "$(id -u):$(id -g)" -e HOME=/tmp "$IMAGE" -c "$INNER"
fi

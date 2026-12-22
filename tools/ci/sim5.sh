#!/usr/bin/env bash
# Denge raporu: 5 tohum, iki profil, ortalamalar.   [TOHUM="5 6 7"] bash tools/ci/sim5.sh [hafta] [bugday]
D="$(dirname "$0")"; W="${1:-16}"
for s in ${TOHUM:-20 1 2 3 4}; do bash "$D/sim.sh" "$W" $s $2; done | node "$D/sim5.mjs"

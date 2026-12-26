#!/bin/sh
# Rebuilds public/garage/ (needs g++ and python3 with numpy and Pillow). usage, from web/: sh src/garage/bake/bake.sh [lightmap samples] [vertex samples] [city samples]
set -e; H=src/garage/bake; D=${GBAKE:-/tmp/garage_bake}; F="-O3 -march=native -ffast-math -fno-finite-math-only -fopenmp"; mkdir -p $D public/garage
g++ $F $H/trace.cpp -o $D/trace; g++ $F $H/city.cpp -o $D/city
npx tsx $H/scene.ts $D; [ "${3:-48}" = 0 ] || $D/city $D ${3:-48}; $D/trace $D ${1:-64} ${2:-96}; python3 $H/pack.py $D public/garage; ls -l public/garage

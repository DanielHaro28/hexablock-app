#!/bin/sh
# D2 0.11.0. Keep the previous single-page export separate.
set -eu
cd "$(dirname "$0")"
for name in 01-domain 02-application 03-adapters 04-frameworks extensibility
do
    d2 "$name.d2" "$name.svg"
done
cd ../../..
refs=$(mktemp)
trap 'rm -f "$refs"' EXIT
dart docs/diagrams/d2/boundaries.dart > "$refs"
python3 docs/diagrams/d2/architecture.py < "$refs"

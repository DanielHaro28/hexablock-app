#!/bin/sh
# D2 0.11.0. Keep the previous single-page export separate.
set -eu
cd "$(dirname "$0")"
for name in 01-domain 02-application 03-adapters 04-frameworks extensibility
do
    d2 "$name.d2" "$name.svg"
done
python3 architecture.py

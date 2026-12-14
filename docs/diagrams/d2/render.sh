#!/bin/sh
# Rebuilds the diagrams from the code: needs D2 0.11.0, Python 3 and, in app/,
# flutter pub get and flutter gen-l10n. With --check it only verifies that the
# generated files are up to date.
set -eu
cd "$(dirname "$0")/../../.."
model=$(mktemp)
trap 'rm -f "$model"' EXIT
dart docs/diagrams/d2/model.dart > "$model"
python3 docs/diagrams/d2/render.py "$model" "$@"

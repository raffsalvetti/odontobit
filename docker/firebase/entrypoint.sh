#!/bin/sh
set -eu

DATA_DIR="/emulator/data/export"
mkdir -p "${DATA_DIR}"

if [ -f "${DATA_DIR}/firebase-export-metadata.json" ]; then
  exec firebase emulators:start --only auth --project demo-odontobit \
    --import="${DATA_DIR}" \
    --export-on-exit="${DATA_DIR}"
fi

exec firebase emulators:start --only auth --project demo-odontobit \
  --export-on-exit="${DATA_DIR}"

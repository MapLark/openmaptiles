#!/bin/bash
# set -e: Exit immediately if a command exits with a non-zero status.
set -e

export SKIP_START_DB_NOWAIT=yes
export BUILD_LEGACY_GENERATE_VECTORTILES=no

./setup_db.sh "$@"
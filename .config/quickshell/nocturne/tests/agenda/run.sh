#!/bin/sh
set -eu
cd "$(dirname "$0")/../../.."
TZ=Europe/Paris PYTHONPATH=nocturne/agenda:nocturne/tests/agenda exec python3 -m unittest discover -s nocturne/tests/agenda "$@"

#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
QT_QPA_PLATFORM=offscreen qmltestrunner6 -import nocturne/tests/stubs -input nocturne/tests/tst_scroll.qml
QT_QPA_PLATFORM=offscreen qmltestrunner6 -import nocturne/tests/stubs -input nocturne/tests/tst_battery.qml

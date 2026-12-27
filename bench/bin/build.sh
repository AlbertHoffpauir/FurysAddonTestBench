#!/bin/sh
# Builds bin/lua. The work is in build.py (Python and a C compiler, no make).
exec python3 "$(dirname "$0")/build.py"

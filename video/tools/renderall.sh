#!/bin/bash
cd /tmp/t
r() { LD_LIBRARY_PATH=/tmp/t/stubs node --expose-gc edit.js /tmp/rec/proj/$1.json > /tmp/rec/render_$1.txt 2>&1; echo "$1 $(tail -1 /tmp/rec/render_$1.txt)"; }
for p in "$@"; do r $p; done

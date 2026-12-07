#!/bin/bash
# usage: mk.sh test.js  -> builds _run_<name>.js and runs it
T=$1; N=$(basename $T .js)
python3 - "$T" "$N" <<'PY'
import sys,re
src=open('/home/user/Downtown-Dirty-Money/index.html',encoding='utf-8').read()
s=src.rfind('<script>'); e=src.rfind('</script>')
game=src[s+8:e]
open('/tmp/t/_run_%s.js'%sys.argv[2],'w').write(open('/tmp/t/head.js').read()+'\n'+game+'\n;(function(){\n'+open(sys.argv[1]).read()+'\n})();\n')
PY
LD_LIBRARY_PATH=/tmp/t/stubs node --max-old-space-size=2048 /tmp/t/_run_$N.js

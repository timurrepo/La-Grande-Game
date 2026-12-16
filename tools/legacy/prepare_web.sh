#!/bin/bash
# Готовит веб-часть MathClub для iOS 9+: ES5 через Babel, полифилы core-js и <dialog>.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WEB="$ROOT/MathClub/Web"
cd "$ROOT/tools/legacy"
npm install --no-audit --no-fund --loglevel=error
npx babel "$WEB" --out-dir "$WEB" --config-file "$ROOT/tools/legacy/babel.config.json"
cp node_modules/core-js-bundle/minified.js "$WEB/polyfills.js"
cp node_modules/dialog-polyfill/dist/dialog-polyfill.js "$WEB/dialog-polyfill.js"
cp node_modules/dialog-polyfill/dist/dialog-polyfill.css "$WEB/dialog-polyfill.css"
python3 - "$WEB/index.html" << 'PY'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
head = '<link rel="stylesheet" href="dialog-polyfill.css"><script src="polyfills.js"></script><script src="dialog-polyfill.js"></script>'
reg = '<script>if(!window.HTMLDialogElement){[].forEach.call(document.querySelectorAll("dialog"),function(d){dialogPolyfill.registerDialog(d)})}</script>'
if "polyfills.js" not in s:
    block = head + reg
    i = s.find('<script src="mobile.js">')
    if i < 0:
        i = s.find('<script')
    s = s[:i] + block + s[i:] if i >= 0 else s + block
open(p, "w", encoding="utf-8").write(s)
PY
echo "Web prepared for iOS 9+"

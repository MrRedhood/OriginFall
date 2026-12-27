#!/bin/bash
set -eu
here=$(cd "$(dirname "$0")" && pwd)
cd "jobs/$1"
blender -b *.blend -t 3 --python-exit-code 1 -P "$here/render.py" > renderlog 2>&1

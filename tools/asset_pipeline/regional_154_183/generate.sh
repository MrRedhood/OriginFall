#!/bin/bash
set -eu
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "jobs/$1"
blender -b -t 2 --python-exit-code 1 -P "$here/build.py" -- "jobs/$1" > "jobs/$1/log" 2>&1

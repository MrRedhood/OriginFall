#!/bin/bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
if [ "$#" -eq 0 ]; then set -- {134..153}; fi
work=$(mktemp -d)
echo "Build directory $work"
cd "$work"
for i in "$@"; do
 [[ $i =~ ^(13[4-9]|14[0-9]|15[0-3])$ ]]
 bash "$here/generate.sh" "$i"
 bash "$here/inspect.sh" "$i"
done
bash "$here/import.sh" "$@"
python3 "$here/package.py" "$@"

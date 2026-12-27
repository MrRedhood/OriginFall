#!/bin/bash
set -euo pipefail
export OPENBLAS_NUM_THREADS=1
here=$(cd "$(dirname "$0")" && pwd)
if [ "$#" -eq 0 ]; then set -- {154..183}; fi
work=$(mktemp -d)
echo "Build directory $work"
cd "$work"
for i in "$@"; do
 [[ $i =~ ^(15[4-9]|1[67][0-9]|18[0-3])$ ]]
 bash "$here/generate.sh" "$i"
 bash "$here/inspect.sh" "$i"
done
bash "$here/import.sh" "$@"
python3 "$here/package.py" "$@"

#!/usr/bin/env bash
# Verify gate for cursor-harness: every tracked shell and Python file parses, then the tests run.
# Portable to bash 3.2 (macOS): no mapfile, no readarray.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 1

status=0

while IFS= read -r f; do
    [ -f "$f" ] || continue
    if ! bash -n "$f" 2>/dev/null; then
        echo "shell syntax error: $f" >&2
        bash -n "$f" 2>&1 | head -3 >&2
        status=1
    fi
done < <(git ls-files '*.sh')

while IFS= read -r f; do
    [ -f "$f" ] || continue
    if ! python3 -m py_compile "$f" 2>/dev/null; then
        echo "python syntax error: $f" >&2
        status=1
    fi
done < <(git ls-files '*.py')

find . -name '__pycache__' -type d -prune -exec rm -rf {} + 2>/dev/null

if ! bash scripts/test-cloud-bootstrap.sh; then
    status=1
fi

if [ "$status" -eq 0 ]; then
    echo "verify: all tracked files parse and the tests pass"
fi
exit "$status"

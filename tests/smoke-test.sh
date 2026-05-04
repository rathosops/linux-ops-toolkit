#!/usr/bin/env bash

set -euo pipefail

for script in scripts/*.sh; do
  echo "Testing $script"
  test -x "$script"
  "$script" --help > /dev/null || true
done

echo "Smoke test completed."
#!/bin/bash
# Smallest possible smoke test: install + run 1 prompt + show result.
# Use this to verify the whole pipeline end-to-end.

set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"

echo "=== Snapdragon NPU LLM smoke test ==="

"$HERE/scripts/install.sh"
echo
echo "--- Running test prompt ---"
"$HERE/scripts/run.sh" "What is the capital of France?"

cat <<EOF

If you see "The capital of France is Paris" above + a tok/s number,
your phone's Hexagon NPU is now serving LLM inference.

Next steps:
  - $HERE/scripts/benchmark.sh           # 5-prompt benchmark
  - $HERE/scripts/run.sh "your prompt"   # interactive use
  - $HERE/docs/COMPILING_NEW_MODELS.md   # compile your own models
EOF

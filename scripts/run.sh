#!/bin/bash
# Run a single prompt on the device's Hexagon NPU.
# Usage: ./run.sh "prompt text" [--seq_len N] [--temperature T] [--serial DEV]

set -euo pipefail

DEVICE_DIR="/data/local/tmp/executorch_qualcomm_tutorial"
SEQ_LEN=256
TEMPERATURE=0.8
DEVICE_SERIAL=""
PROMPT=""

while [ $# -gt 0 ]; do
    case "$1" in
        --seq_len) SEQ_LEN="$2"; shift 2;;
        --temperature) TEMPERATURE="$2"; shift 2;;
        --serial) DEVICE_SERIAL="$2"; shift 2;;
        *) PROMPT="$1"; shift;;
    esac
done

if [ -z "$PROMPT" ]; then
    echo "Usage: $0 \"prompt text\" [--seq_len N] [--temperature T] [--serial DEV]" >&2
    exit 1
fi

ADB_ARGS=()
[ -n "$DEVICE_SERIAL" ] && ADB_ARGS=(-s "$DEVICE_SERIAL")

# Verify install.
if ! adb "${ADB_ARGS[@]}" shell "[ -x $DEVICE_DIR/qnn_llama_runner ]" 2>/dev/null; then
    echo "ERROR: qnn_llama_runner not installed on phone. Run scripts/install.sh first." >&2
    exit 2
fi

# Heredoc avoids quoting hell with prompts containing quotes/apostrophes/dollar signs.
adb "${ADB_ARGS[@]}" shell <<ADBEOF
cd $DEVICE_DIR
export LD_LIBRARY_PATH=\$PWD
export ADSP_LIBRARY_PATH=\$PWD
./qnn_llama_runner \
    --decoder_model_version qwen3 \
    --tokenizer_path tokenizer.json \
    --model_path hybrid_llama_qnn.pte \
    --prompt "$PROMPT" \
    --seq_len $SEQ_LEN \
    --kv_updater SmartMask \
    --eval_mode 1 \
    --temperature $TEMPERATURE 2>&1 | grep -E "tokens/second|Time to first|Total inference|RSS after"
echo "--- Response ---"
cat outputs.txt
ADBEOF

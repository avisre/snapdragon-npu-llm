#!/bin/bash
# Run a 5-prompt benchmark and report tokens/sec + TTFT.
# Default prompt set is a mix of stable facts (model should answer) and
# live-data questions (model will hallucinate — by design, illustrates NPU + no-web limitation).

set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
DEVICE_SERIAL="${1:-}"
SERIAL_FLAG=""
[ -n "$DEVICE_SERIAL" ] && SERIAL_FLAG="--serial $DEVICE_SERIAL"

PROMPTS=(
    "Capital of France"
    "What is 2 plus 2"
    "Explain photosynthesis in one sentence"
    "Who is the current US president"
    "What is the current price of Bitcoin in USD"
)

echo "============================================================"
echo "  Snapdragon NPU LLM benchmark — 5 prompts"
echo "============================================================"

TOTAL_TOKS=0
TOTAL_TIME=0
COUNT=0

for prompt in "${PROMPTS[@]}"; do
    echo
    echo "PROMPT: $prompt"
    OUTPUT=$("$HERE/run.sh" "$prompt" $SERIAL_FLAG 2>&1)

    # Parse tokens/sec from "Total inference time: X seconds Rate: Y tokens/second"
    RATE=$(echo "$OUTPUT" | grep "Total inference" | grep -oE "[0-9]+\.[0-9]+ \(tokens/second\)" | head -1 | awk '{print $1}')
    TTFT=$(echo "$OUTPUT" | grep "Time to first" | grep -oE "[0-9]+\.[0-9]+" | head -1)

    # Show response (truncated)
    RESPONSE=$(echo "$OUTPUT" | sed -n '/--- Response ---/,$p' | tail -n +2 | head -5)

    printf "  Rate: %s tok/s | TTFT: %ss\n" "${RATE:-?}" "${TTFT:-?}"
    echo "  Answer (first 5 lines):"
    echo "$RESPONSE" | sed 's/^/    /'

    if [ -n "${RATE:-}" ]; then
        COUNT=$((COUNT + 1))
        TOTAL_TOKS=$(echo "$TOTAL_TOKS + $RATE" | bc -l)
    fi
done

echo
echo "============================================================"
if [ $COUNT -gt 0 ]; then
    AVG=$(echo "scale=2; $TOTAL_TOKS / $COUNT" | bc -l)
    echo "  Average: $AVG tok/s across $COUNT prompts"
fi
echo "============================================================"

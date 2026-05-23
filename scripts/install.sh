#!/bin/bash
# One-shot installer: detect device SoC, download matching K9FxNa bundle, push to phone.
# Idempotent — safe to re-run.

set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
DEVICE_SERIAL="${1:-}"
ADB_ARGS=()
[ -n "$DEVICE_SERIAL" ] && ADB_ARGS=(-s "$DEVICE_SERIAL")

DEVICE_DIR="/data/local/tmp/executorch_qualcomm_tutorial"
CACHE_DIR="${SNAPDRAGON_NPU_CACHE:-$HOME/.cache/snapdragon-npu-llm}"

# 1. Detect SoC.
echo "==> Detecting SoC..."
eval "$("$HERE/detect_soc.sh" "$DEVICE_SERIAL")"
echo "    SoC: $SOC_MODEL ($MARKETING_NAME)"
echo "    Hexagon arch: $HEXAGON_ARCH"
echo "    K9FxNa repo: $K9FXNA_REPO"

if [ -z "$K9FXNA_REPO" ]; then
    cat >&2 <<EOF
ERROR: No pre-compiled K9FxNa bundle for $MARKETING_NAME ($HEXAGON_ARCH) yet.
You can compile your own via Qualcomm AI Hub. See docs/COMPILING_NEW_MODELS.md.
EOF
    exit 6
fi

# 2. Ensure huggingface_hub Python package available.
echo "==> Checking Python deps..."
if ! python3 -c "import huggingface_hub" 2>/dev/null; then
    echo "    Installing huggingface_hub..."
    pip install --user huggingface_hub
fi

# 3. Download bundle (cached).
BUNDLE_DIR="$CACHE_DIR/${K9FXNA_REPO//\//_}"
mkdir -p "$CACHE_DIR"
if [ ! -f "$BUNDLE_DIR/hybrid_llama_qnn.pte" ]; then
    echo "==> Downloading $K9FXNA_REPO from HuggingFace (one-time, ~920 MB)..."
    python3 -c "
from huggingface_hub import snapshot_download
import sys
path = snapshot_download(repo_id='$K9FXNA_REPO', local_dir='$BUNDLE_DIR')
print(f'Downloaded to: {path}', file=sys.stderr)
"
else
    echo "==> Bundle already cached at $BUNDLE_DIR"
fi

# 4. Unzip runner if needed.
RUNNER_DIR="$BUNDLE_DIR/qnn_llama_runner"
if [ ! -f "$RUNNER_DIR/qnn_llama_runner" ]; then
    echo "==> Extracting runner..."
    cd "$BUNDLE_DIR"
    unzip -o -q qnn_llama_runner.zip
    cd - >/dev/null
fi

# 5. Push to phone.
echo "==> Pushing to phone: $DEVICE_DIR"
adb "${ADB_ARGS[@]}" shell "mkdir -p $DEVICE_DIR"
for f in libQnnHtp.so libQnnSystem.so \
         libQnnHtpV69Stub.so libQnnHtpV73Stub.so libQnnHtpV75Stub.so libQnnHtpV79Stub.so \
         libQnnHtpV69Skel.so libQnnHtpV73Skel.so libQnnHtpV75Skel.so libQnnHtpV79Skel.so \
         libqnn_executorch_backend.so qnn_llama_runner; do
    [ -f "$RUNNER_DIR/$f" ] && adb "${ADB_ARGS[@]}" push "$RUNNER_DIR/$f" "$DEVICE_DIR/" >/dev/null
done
adb "${ADB_ARGS[@]}" push "$BUNDLE_DIR/tokenizer.json" "$DEVICE_DIR/" >/dev/null
adb "${ADB_ARGS[@]}" push "$BUNDLE_DIR/hybrid_llama_qnn.pte" "$DEVICE_DIR/" >/dev/null

# 6. Make runner executable.
adb "${ADB_ARGS[@]}" shell "chmod +x $DEVICE_DIR/qnn_llama_runner"

cat <<EOF

==> Install complete.

  Phone:        $MARKETING_NAME ($SOC_MODEL, Hexagon $HEXAGON_ARCH)
  Bundle:       $K9FXNA_REPO
  Phone dir:    $DEVICE_DIR
  Status:       $SUPPORT_STATUS

Run a prompt:
  $HERE/run.sh "Capital of France"

Benchmark:
  $HERE/benchmark.sh
EOF

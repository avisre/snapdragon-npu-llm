# Compiling New Models for Hexagon NPU

K9FxNa published one model. To get others (Llama-3.2-1B, Gemma-3-1B, Qwen2.5-1.5B, your fine-tune, etc.) on the v69 NPU, you do exactly what K9FxNa did. This document is the recipe.

## What's actually involved (the honest truth)

K9FxNa didn't write low-level Hexagon code or DSP kernels. The breakdown of what they actually did:

| Step | Effort | What they did |
|---|---|---|
| Download ExecuTorch source | 5 min | `git clone https://github.com/pytorch/executorch` |
| Install Qualcomm QAIRT SDK | 30 min | Register Qualcomm account, run installer (~2 GB) |
| Install Hexagon SDK | 30 min | Same account, separate installer |
| Install AIMET | 15 min | `pip install aimet-onnx` (cp310 wheel) |
| Run the export recipe | ~1 hour | `python llama.py -m SM8450 --decoder_model qwen3-0_6b ...` |
| Bundle output with runtime libs | 10 min | zip the .pte + qnn_llama_runner.zip |
| Upload to HF | 5 min | `huggingface-cli upload` |

**Total: one focused afternoon.** Not weeks. Not months. The whole low-level NPU stack (Hexagon kernels, HMX scheduling, INT4 matmul tiles) is in Qualcomm's closed-source libraries that come with the SDK — K9FxNa didn't touch any of that.

## Recipe A: Use Qualcomm AI Hub (cloud-compile, no SDK install needed)

Easiest path. Compile happens in Qualcomm's cloud, you get a tarball back.

### Setup (one-time)

```bash
# Create venv with Python 3.10 (aimet wheel is cp310-only)
uv venv --python 3.10 ~/qai_hub_venv
source ~/qai_hub_venv/bin/activate

pip install qai-hub qai-hub-models
pip install "qai-hub-models[llama-v3-2-1b-instruct]"  # or other model extras

qai-hub configure --api_token YOUR_TOKEN_FROM_app.aihub.qualcomm.com_settings
```

### Compile for SM8450 / Hexagon v69

```bash
python -m qai_hub_models.models.llama_v3_2_1b_instruct.export \
    --device "Samsung Galaxy S22 5G" \
    --device-os 13 \
    --precision w4a16 \
    --checkpoint DEFAULT_W4A16 \
    --output-dir ./build_v69_llama1b
```

Compile time: ~30-60 min. Output: a Genie bundle (`.bin` files + tokenizer + `genie_config.json`) in `./build_v69_llama1b/`.

### Compile for newer Snapdragon generations

Replace `--device` value:

| Target | `--device` string |
|---|---|
| 8 Gen 1 (v69) | `"Samsung Galaxy S22 5G"` |
| 8 Gen 2 (v73) | `"Samsung Galaxy S23"` |
| 8 Gen 3 (v75) | `"Samsung Galaxy S24"` |
| 8 Elite (v79) | `"Samsung Galaxy S25"` |
| 8 Elite Gen 5 (v81) | `"Samsung Galaxy S26"` (if AI Hub has added it) |

Also valid: `"Xiaomi 12"` for SM8450, `"OnePlus 12"` for SM8650, etc. Run `qai-hub list-devices` to see the full list.

### Available models in qai-hub-models

```bash
python -c "import qai_hub_models.models; help(qai_hub_models.models)" | head -50
```

Notable LLMs:
- `llama_v3_2_1b_instruct` (1B, w4a16, multi-arch)
- `plamo_1b` (1B, "edge mobile" focus, license-clean)
- `qwen3_0_6b` (0.6B, unpublished but recipe exists)
- `qwen2_5_1_5b_instruct` (1.5B, larger)
- `phi_3_5_mini_instruct` (3.5B, biggest that fits)

## Recipe B: Local compile with ExecuTorch (Recipe K9FxNa used)

If you want the `.pte` format compatible with this repo's runner directly:

### Setup (one-time, more involved)

```bash
# Install Qualcomm QAIRT SDK (account required at qpm.qualcomm.com)
# Land at: /opt/qcom/aistack/qairt/2.39.0.250926/
export QNN_SDK_ROOT=/opt/qcom/aistack/qairt/2.39.0.250926

# Install Hexagon SDK (account required, sometimes separate installer)
export HEXAGON_SDK_ROOT=/opt/hexagon/6.4.0.2

# Install Android NDK r27+
export ANDROID_NDK=/opt/android-ndk-r27b

# Clone and build ExecuTorch
git clone -b viable/strict https://github.com/pytorch/executorch.git
cd executorch
./install_executorch.sh
./backends/qualcomm/scripts/build.sh --release
```

### Compile a model for v69

```bash
python examples/qualcomm/oss_scripts/llama/llama.py \
    -b build-android \
    -s YOUR_DEVICE_SERIAL \
    -m SM8450 \
    --temperature 0 \
    --model_mode hybrid \
    --max_seq_len 1024 \
    --prefill_ar_len 128 \
    --decoder_model qwen3-0_6b \
    --prompt "hello"
```

Outputs `qnn_llama.pte` (or similar) in the build directory. Bundle it with the QAIRT runtime libs (`$QNN_SDK_ROOT/lib/aarch64-android/libQnn*.so` + `lib/hexagon-v69/unsigned/libQnnHtpV69Skel.so`) to make a deployable bundle equivalent to K9FxNa's.

### Valid `--decoder_model` values (from ExecuTorch master)

```
llama3_1b, llama3_3b, llama3_8b
llama3_2_1b_instruct, llama3_2_3b_instruct
qwen2_5_0_5b, qwen2_5_1_5b
qwen3_0_6b
gemma-2b, gemma2-2b, gemma3-1b
phi3_mini, phi3_5_mini
stories110m  (testing)
```

## Recipe C: Convert a HuggingFace model not in the recipe list

If your model isn't in either `qai_hub_models.models.*` or ExecuTorch's `--decoder_model` list, you'll need to:

1. Define a wrapper class inheriting from `qai_hub_models.models._shared.llm.model.LLMBase`
2. Implement `forward_prefill` and `forward_decode` with the right tensor shapes
3. Register it in `qai_hub_models.models.YOUR_MODEL`
4. Run `python -m qai_hub_models.models.YOUR_MODEL.export ...`

Concrete examples to copy: `qai_hub_models/models/llama_v3_2_1b_instruct/model.py`.

Effort: 1-2 days for an experienced PyTorch developer. The model's KV-cache shape, attention pattern, and tokenizer need to be wired up correctly.

## Recipe D: Multi-arch bundling

K9FxNa's trick: compile separately for each Hexagon arch, then bundle ALL the resulting Skel libraries in one zip. The runner picks the right one based on the device's Hexagon version at load time.

```bash
# Compile separately for each target
for SOC in SM8450 SM8550 SM8650 SM8750; do
    qai-hub submit-compile --device "..." --model ... --output-dir build_$SOC
done

# Bundle all Skels into one zip
mkdir my_multi_arch_bundle/
cp $QNN_SDK_ROOT/lib/hexagon-v{69,73,75,79}/unsigned/libQnnHtpV*Skel.so my_multi_arch_bundle/
cp $QNN_SDK_ROOT/lib/aarch64-android/libQnnHtpV{69,73,75,79}Stub.so my_multi_arch_bundle/
# Pick ONE .pte (they're arch-specific) and ship per-arch .pte downloads
```

Modern way: use Play Asset Delivery's targeted assets so each device downloads only its matching `.pte` (~700-900 MB per arch).

## Want to publish your compiled bundle?

Massive contribution to the community. Pattern after K9FxNa:

```bash
huggingface-cli upload yourname/Llama-3.2-1B-SM8450-Hybrid ./build/ . \
    --repo-type model \
    --commit-message "Llama-3.2-1B compiled for Hexagon v69 / Snapdragon 8 Gen 1"
```

Open a PR to this repo's `scripts/detect_soc.sh` to add your bundle to the lookup table.

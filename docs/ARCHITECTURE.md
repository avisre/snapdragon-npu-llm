# Architecture: How an LLM Actually Reaches the Hexagon NPU

This document is for the curious — or for AI agents that need to debug a failed install.

## The stack from prompt to NPU

```
┌──────────────────────────────────────────────────────────────────┐
│  Host (your laptop)                                              │
│  ./scripts/run.sh "Capital of France"                            │
│  └─ adb shell ─────────────────────────────────────┐             │
└─────────────────────────────────────────────────────┼────────────┘
                                                      │
┌─────────────────────────────────────────────────────▼────────────┐
│  Phone (Android shell user, UID 2000)                            │
│  /data/local/tmp/executorch_qualcomm_tutorial/                   │
│                                                                  │
│  qnn_llama_runner (the ExecuTorch CLI executor)                  │
│  ├─ Reads hybrid_llama_qnn.pte                                   │
│  │     ↓ ExecuTorch unpacks methods (kv_forward, etc.)           │
│  ├─ Loads tokenizer.json (Qwen3 HF tokenizer)                    │
│  ├─ Selects QNN delegate (backend type 2 = QNN ExecuTorch)       │
│  │     ↓ libqnn_executorch_backend.so                            │
│  ├─ Picks Hexagon arch from compiled metadata in .pte (v69)      │
│  │     ↓ dlopen libQnnHtp.so (top-level)                         │
│  │     ↓ dlopen libQnnHtpV69Stub.so (CPU-side dispatcher)        │
│  │     ↓ dlopen libQnnSystem.so (logging, allocation)            │
│  └─ For each forward pass:                                       │
│     ├─ Allocate ION buffer (cdsprpc DMA)                         │
│     ├─ FastRPC call into CDSP domain 3                           │
│     │     ↓ /dev/cdsprpc-smd (kernel driver)                     │
└─────────────────────────────────────────────────────┼────────────┘
                                                      │
┌─────────────────────────────────────────────────────▼────────────┐
│  Compute DSP user PD (domain 3, on the Hexagon NPU itself)       │
│  Runs:                                                            │
│  ├─ fastrpc_shell_unsigned_3 (signed by Qualcomm)                │
│  │     ↓ /vendor/dsp/cdsp/fastrpc_shell_unsigned_3               │
│  ├─ libQnnHtpV69Skel.so (the actual NPU code, HVX+HMX kernels)   │
│  └─ libQnnHtpV69.so (top-level QNN HTP entry, runs on DSP)       │
│                                                                  │
│  Hexagon HMX/HVX vector units actually execute the matmul.       │
└──────────────────────────────────────────────────────────────────┘
```

The CDSP (Compute Digital Signal Processor) is **domain 3** in Qualcomm's fastrpc taxonomy. The libraries split into two halves: a `*Stub.so` runs on the application CPU and marshals calls, a matching `*Skel.so` runs on the DSP. Both must have matching Hexagon arch (v69 here).

## Why earlier attempts crashed

### PocketPal AI v1.11.21
- Ships its OWN `libggml-htp-v69.so` from llama.cpp's ggml-hexagon backend.
- That backend's v69 build target was added to CMakeLists but apparently never properly built/tested by maintainers.
- Crashes at `htp_iface_start+0x56C` for both Q4_0 and Q8_0 — same offset, proving it's a backend bug not a quant issue.

**What's different here**: this repo uses `libQnnHtpV69*.so` from Qualcomm's QAIRT SDK (NOT llama.cpp's hexagon backend). These are the canonical Qualcomm-built binaries, verified to work because Local Dream uses them daily for SD1.5.

### KanTV v1.6.9 (ggml-hexagon prebuilt)
- Same llama.cpp ggml-hexagon backend.
- Ships only `libggmlop-skelv75.so` in assets — no v69 skel.
- App crashes with `java.lang.UnsatisfiedLinkError` before reaching the chat UI.

**What's different**: K9FxNa's `qnn_llama_runner.zip` ships matched V69 Skel + Stub libraries.

### MNN Chat 0.8.3
- `libMNN.so` was built without QNN backend in the public APK.
- Setting `backend_type=qnn` in config.json silently falls back to CPU.
- 1-prompt run took 65 seconds vs 5 seconds on CPU — proves silent fallback.

**What's different**: ExecuTorch's QNN delegate IS compiled in `libqnn_executorch_backend.so` which K9FxNa bundles.

## Verifying NPU is actually used (not silent CPU fallback)

After running a prompt, check logcat:

```bash
adb logcat -d | grep -iE 'qnn|cdsp|fastrpc|HtpV69'
```

Look for:
- `Successfully opened file libQnnHtpV69Skel.so` ← Skel library actually loaded on DSP
- `Created user PD on domain 3` ← User process domain on Compute DSP
- `fastrpc_apps_user.c: ... domain 3` ← fastrpc calls to NPU
- `[Qnn ExecuTorch]: Initialize Qnn backend parameters for Qnn executorch backend type 2` ← QNN backend selected

If you see these, the NPU is doing the work. If you only see `MNNJNI: CPU Group:` lines and no QNN messages, you're on CPU fallback.

## Why the .pte format is arch-locked

The `hybrid_llama_qnn.pte` file is an ExecuTorch program with a serialized **QNN context binary** embedded in it. The QNN context binary is HMX-kernel-scheduled code targeting a specific Hexagon architecture. Newer Hexagon versions are NOT backward-compatible with older context binaries (verified by ExecuTorch issue #4973: loading a v75-compiled model on a v73 device fails with `Request feature arch with value 75 unsupported`).

This means deployment must ship one `.pte` per arch, OR rely on K9FxNa's trick of packaging multiple Skel libraries inside the bundle (the `qnn_llama_runner.zip` ships v69 + v73 + v75 + v79 Skels; the runner picks the right one based on the device's Hexagon arch at load time).

## Why we can't run a v73-compiled model on v69

The HMX kernel scheduler emits different VLIW packet layouts per Hexagon version. v73 introduced INT4 weight quantization tiles; v69 doesn't have those. A v73 model trying to load on v69 hardware fails at deserialize time with an arch mismatch error from `QnnContextCustomProtocol`.

Conversely, a v69 model COULD theoretically run on v73 hardware (newer chips have backward-compatible vector ISA), but Qualcomm's QnnContext deserializer still rejects it on arch mismatch as a precaution. So in practice: per-arch binaries, always.

## What's inside `qnn_llama_runner`

Reverse-engineering via strings + size shows it's an ExecuTorch CLI built from `pytorch/executorch/examples/qualcomm/oss_scripts/llama/qnn_llama_runner.cpp`. ~84 MB statically linked. Components:
- ExecuTorch core runtime (~30 MB)
- tokenizers library (HF tokenizers C++ port, ~15 MB)
- Qwen3/Llama chat template handling (small)
- QNN backend delegate (statically baked, links against the dynamic Qnn*.so libraries)
- Statically-linked C++ std lib (~10 MB)

## Filesystem layout on device

```
/data/local/tmp/executorch_qualcomm_tutorial/
├── qnn_llama_runner                  (84 MB, ExecuTorch CLI)
├── hybrid_llama_qnn.pte              (888 MB, model + embedded QNN context binary)
├── tokenizer.json                    (11 MB, Qwen3 BPE tokenizer)
├── libqnn_executorch_backend.so      (614 KB, ET ↔ QNN bridge)
├── libQnnHtp.so                      (2.4 MB, top-level QNN)
├── libQnnSystem.so                   (2.5 MB, QNN runtime)
├── libQnnHtpV69Stub.so               (708 KB, CPU stub for v69 = SD 8 Gen 1)
├── libQnnHtpV69Skel.so               (9.2 MB, DSP code for v69)
├── libQnnHtpV{73,75,79}Stub.so       (multi-arch support for newer phones)
├── libQnnHtpV{73,75,79}Skel.so       (multi-arch support)
└── outputs.txt                       (written by runner after generation)
```

## Memory profile

From the runner's logs:
```
RSS after prompt prefill:        914 MiB
RSS after finishing generation:  914 MiB
```

So ~900 MB peak working set for Qwen3-0.6B. Most of that is the model weights (decompressed and DMA'd into ION buffers shared with the DSP). KV cache lives in VTCM on the DSP itself (8 MB on v69).

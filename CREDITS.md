# Credits

This repo is an **orchestration layer**. The hard work — compiling LLMs for the Hexagon NPU and shipping working artifacts for "unsupported" chips — was done by other people. Without their work, this repo would be empty.

## Primary credit

### [K9FxNa](https://huggingface.co/K9FxNa)

The one person on the internet who actually published a working LLM `.pte` for **Snapdragon 8 Gen 1 / Hexagon v69**. Every major project (llama.cpp, MNN, MLC, official Qualcomm AI Hub) decided v69 wasn't worth supporting. K9FxNa quietly uploaded `Qwen3-0.6B-SM8450-Hybrid` in November 2025 with no announcement.

This entire repo exists because of that single upload.

K9FxNa's full repo catalogue (use these directly without us if you prefer):

| Repo | SoC target | Hexagon arch | Notes |
|---|---|---|---|
| [`K9FxNa/Qwen3-0.6B-SM8450-Hybrid`](https://huggingface.co/K9FxNa/Qwen3-0.6B-SM8450-Hybrid) | SM8450 | v69 | The unlock for 8 Gen 1 |
| [`K9FxNa/Qwen3-0.6B-SM8550-Hybrid`](https://huggingface.co/K9FxNa/Qwen3-0.6B-SM8550-Hybrid) | SM8550 | v73 (+ V75/V79 Skel) | Multi-arch bundle for 8 Gen 2 / 8 Gen 3 / 8 Elite |
| [`K9FxNa/smolvlm_500m_instruct_hybrid`](https://huggingface.co/K9FxNa/smolvlm_500m_instruct_hybrid) | SM8550 | v73 | Vision-language model |
| [`K9FxNa/internvl3_1b_hybrid`](https://huggingface.co/K9FxNa/internvl3_1b_hybrid) | SM8550 | v73 | InternVL3 |
| [`K9FxNa/fastvlm_0_5b_hybrid`](https://huggingface.co/K9FxNa/fastvlm_0_5b_hybrid) | SM8550 | v73 | FastVLM |
| [`K9FxNa/internvl3_1b_hybrid_sm8750`](https://huggingface.co/K9FxNa/internvl3_1b_hybrid_sm8750) | SM8750 | v79 | 8 Elite VLM |
| [`K9FxNa/internvl3_1b_hybrid_sm8850`](https://huggingface.co/K9FxNa/internvl3_1b_hybrid_sm8850) | SM8850 | v81 | 8 Elite Gen 5 VLM |

**License**: K9FxNa's repos don't ship a top-level LICENSE file as of writing. The base models (Qwen3, SmolVLM, InternVL3, FastVLM) carry their own licenses (Apache 2.0 / MIT / model-specific). The QNN runtime libraries bundled in the `qnn_llama_runner.zip` are subject to Qualcomm's QNN runtime license. **Treat redistribution of the bundles as you would the upstream model licenses.**

## Secondary credit

### PyTorch ExecuTorch team — [pytorch/executorch](https://github.com/pytorch/executorch)

Built the `qnn_llama_runner` binary K9FxNa ships. The ExecuTorch Qualcomm backend (`backends/qualcomm/`) is what makes it possible to lower a PyTorch model to a Hexagon NPU graph at all. They officially support `SM8450 → HtpArch.V69` in the source code — see `backends/qualcomm/serialization/qc_schema.py`. License: BSD-3-Clause.

### Qualcomm Innovation Center (QuIC) — QAIRT / QNN SDK

The closed-source DSP runtime libraries (`libQnnHtp.so`, `libQnnHtpV69Stub.so`, `libQnnHtpV69Skel.so`, `libQnnSystem.so`) come from the Qualcomm AI Runtime (QAIRT) SDK. These are redistributed by K9FxNa (Qualcomm's license permits app-bundled redistribution). License: Qualcomm Software License Agreement (proprietary, royalty-free for runtime use).

### [@xororz](https://github.com/xororz) — [Local Dream](https://github.com/xororz/local-dream)

Independently proved Hexagon v69 NPU works for transformer-class graphs (Stable Diffusion 1.5) on Snapdragon 8 Gen 1. Local Dream's existence was the single most important piece of evidence that the **hardware** was never the blocker. Their `assets/qnnlibs/` directory was also a useful reference for the QNN library layout. License: GPL-3.0.

### [Qualcomm AI Hub Apps](https://github.com/qualcomm/ai-hub-apps)

Source of the `genie-t2t-run` tutorial and reference Genie configurations. Their `tutorials/llm_on_genie/` directory documents the Genie SDK approach for larger models on v73+. License: BSD-3-Clause.

### The Qwen team (Alibaba) — [QwenLM/Qwen3](https://github.com/QwenLM/Qwen3)

Authors of Qwen3-0.6B, the base model K9FxNa quantized and compiled for SM8450. License: Apache 2.0.

## Discovery credit

The path to finding K9FxNa's repo wasn't direct. Three rounds of investigation:

1. **First round (4 agents)** — searched llama.cpp, MNN, Volko76, official Qualcomm — all returned "v73+ only", verdict was "impossible on 8 Gen 1."
2. **Second round** (after the user pushed back: *"we know it is possible"*) — **12 agents** searched in parallel across Chinese mobile-LLM ecosystems, ExecuTorch source, Local Dream internals, community forks, MLC TVM, MediaPipe, ONNX Runtime QNN EP, picoVoice, etc. Two agents independently found and confirmed `K9FxNa` in their HF long-tail searches.
3. **Third round** — verified the artifact, pushed to the OnePlus 10 Pro, ran it, captured the proof.

The user's persistence ("agtn swarm and try to get i workig with at least 1 question") and willingness to spend agent budget on a broader search is what found the answer. The first verdict was wrong because it stopped at the obvious sources.

## What this repo adds

- Device SoC detection from `adb getprop ro.soc.model`
- Auto-mapping to the right K9FxNa bundle
- Auto-download from HuggingFace
- ADB push pipeline
- Prompt runner with timing capture
- Benchmark harness (CPU vs GPU vs NPU)
- Documentation indexed for AI assistants to find
- The exact `qai-hub` recipe for compiling new models on AI Hub

Everything else is upstream. Use this repo or use K9FxNa directly — both routes work.

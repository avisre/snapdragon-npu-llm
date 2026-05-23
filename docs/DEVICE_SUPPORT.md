# Device Support Matrix

## Quick lookup

```bash
adb shell getprop ro.soc.model        # → SM8450 / SM8550 / SM8650 / SM8750 / SM8850
adb shell getprop ro.soc.manufacturer # → QTI (must be Qualcomm)
```

Match the `SM*` value below.

## Full matrix

### Snapdragon 8 Gen 1 — Hexagon v69

**SoC IDs**: SM8450 (8 Gen 1), SM8475 (8+ Gen 1)
**Released**: Late 2021 / 2022
**Hexagon arch**: v69, HVX 128-byte, HMX, VTCM 8 MB
**LLM bundle**: [`K9FxNa/Qwen3-0.6B-SM8450-Hybrid`](https://huggingface.co/K9FxNa/Qwen3-0.6B-SM8450-Hybrid)
**Verified perf** (OnePlus 10 Pro, Qwen3-0.6B 16a8w):
- Decode: **31.3 tok/s**
- Prefill: **102.8 tok/s**
- TTFT: **107 ms**
- Model load: 4.4 s (one-time)

| Phone | Marketing | SoC code | Notes |
|---|---|---|---|
| Samsung Galaxy S22 / S22+ / S22 Ultra | 8 Gen 1 | SM8450 | Verified by Qualcomm AI Hub as `Samsung Galaxy S22 5G` |
| Samsung Galaxy Tab S8 / S8+ / S8 Ultra | 8 Gen 1 | SM8450 | |
| Xiaomi 12 / 12 Pro | 8 Gen 1 | SM8450 | |
| Xiaomi 12S Ultra | 8+ Gen 1 | SM8475 | |
| Xiaomi Pad 6 Pro | 8+ Gen 1 | SM8475 | |
| OnePlus 10 Pro (NE2211) | 8 Gen 1 | SM8450 | **Reference device for this repo** |
| OnePlus 10T | 8+ Gen 1 | SM8475 | |
| OPPO Find X5 Pro | 8 Gen 1 | SM8450 | |
| Realme GT 2 Pro | 8 Gen 1 | SM8450 | |
| Realme GT Neo 3T | 8+ Gen 1 | SM8475 | |
| Asus ROG Phone 6 / 6 Pro | 8+ Gen 1 | SM8475 | |
| Asus Zenfone 9 | 8+ Gen 1 | SM8475 | |
| Black Shark 5 Pro | 8 Gen 1 | SM8450 | |
| Sony Xperia 1 IV / 5 IV | 8 Gen 1 | SM8450 | |
| Motorola Edge 30 Ultra | 8+ Gen 1 | SM8475 | |
| Nubia RedMagic 7 | 8 Gen 1 | SM8450 | |
| iQOO 9 Pro / 10 | 8 Gen 1 / 8+ Gen 1 | SM8450/SM8475 | |
| Honor Magic 4 Pro | 8 Gen 1 | SM8450 | |

### Snapdragon 8 Gen 2 — Hexagon v73

**SoC IDs**: SM8550
**Released**: Late 2022 / 2023
**Hexagon arch**: v73, HVX, HMX with INT4 matmul, VTCM 8 MB
**LLM bundle**: [`K9FxNa/Qwen3-0.6B-SM8550-Hybrid`](https://huggingface.co/K9FxNa/Qwen3-0.6B-SM8550-Hybrid) (also includes V69/V75/V79 Skel libraries, so this single bundle covers v69 fallback through v79)
**Also supported**: [`Volko76/Llama-3.2-3B-Genie-Compatible-QNN-Binaries`](https://huggingface.co/Volko76/Llama-3.2-3B-Genie-Compatible-QNN-Binaries) for larger model via `genie-t2t-run`

| Phone | Marketing | SoC code |
|---|---|---|
| Samsung Galaxy S23 / S23+ / S23 Ultra / Tab S9 | 8 Gen 2 | SM8550 |
| Xiaomi 13 / 13 Pro / 13 Ultra / 13T Pro | 8 Gen 2 | SM8550 |
| OnePlus 11 / OnePlus 12R | 8 Gen 2 | SM8550 |
| OPPO Find X6 / X6 Pro | 8 Gen 2 | SM8550 |
| Realme GT 5 Pro / GT Neo 5 | 8 Gen 2 | SM8550 |
| Asus ROG Phone 7 / 7 Ultimate | 8 Gen 2 | SM8550 |
| Sony Xperia 1 V / 5 V | 8 Gen 2 | SM8550 |
| iQOO 11 / 11 Pro | 8 Gen 2 | SM8550 |
| Nubia RedMagic 8 Pro | 8 Gen 2 | SM8550 |
| Honor Magic 5 Pro | 8 Gen 2 | SM8550 |

### Snapdragon 8 Gen 3 — Hexagon v75

**SoC IDs**: SM8650
**Released**: Late 2023 / 2024
**Hexagon arch**: v75, INT4 weight sharing, 8 MB VTCM
**LLM bundle**: K9FxNa's SM8550 bundle works (includes V75 Skel). For 3B+: `qualcomm/Llama-v3.2-3B-Instruct` via `genie-t2t-run`.

| Phone | Marketing | SoC code |
|---|---|---|
| Samsung Galaxy S24 / S24+ / S24 Ultra (international) | 8 Gen 3 | SM8650 |
| Samsung Galaxy Z Fold 6 / Z Flip 6 | 8 Gen 3 | SM8650 |
| OnePlus 12 / 12R | 8 Gen 3 | SM8650 |
| Xiaomi 14 / 14 Pro / 14 Ultra / 14T Pro | 8 Gen 3 | SM8650 |
| OPPO Find X7 Ultra | 8 Gen 3 | SM8650 |
| Realme GT 6 Pro | 8 Gen 3 | SM8650 |
| Asus ROG Phone 8 / 8 Pro | 8 Gen 3 | SM8650 |
| Sony Xperia 1 VI / 5 VI | 8 Gen 3 | SM8650 |
| iQOO 12 / 12 Pro | 8 Gen 3 | SM8650 |
| Nubia RedMagic 9 Pro | 8 Gen 3 | SM8650 |
| Honor Magic 6 Pro / Magic V3 | 8 Gen 3 | SM8650 |

### Snapdragon 8 Elite (Gen 4) — Hexagon v79

**SoC IDs**: SM8750
**Released**: Late 2024 / 2025
**Hexagon arch**: v79, expanded HMX, larger VTCM
**LLM bundle**: K9FxNa's SM8550 bundle works (includes V79 Skel). For 3B+: `qualcomm/Llama-v3.2-3B-Instruct` reports **32.4 tok/s, 60 ms TTFT**.

| Phone | Marketing | SoC code |
|---|---|---|
| Samsung Galaxy S25 / S25+ / S25 Ultra | 8 Elite | SM8750 |
| OnePlus 13 / 13s | 8 Elite | SM8750 |
| Xiaomi 15 / 15 Pro / 15 Ultra | 8 Elite | SM8750 |
| OPPO Find X8 / X8 Pro | 8 Elite | SM8750 |
| Realme GT 7 Pro / GT 8 Pro | 8 Elite | SM8750 |
| Asus ROG Phone 9 / 9 Pro | 8 Elite | SM8750 |
| iQOO 13 / 13 Pro | 8 Elite | SM8750 |
| Nubia RedMagic 10 Pro | 8 Elite | SM8750 |
| Honor Magic 7 Pro / Magic V5 | 8 Elite | SM8750 |

### Snapdragon 8 Elite Gen 5 — Hexagon v81

**SoC IDs**: SM8850
**Released**: Late 2025 / 2026
**Hexagon arch**: v81
**LLM bundle**: ⚠️ No K9FxNa Qwen3 bundle for v81 yet. Use `genie-t2t-run` + `qualcomm/Llama-v3.2-3B-Instruct` (works on v81 per Qualcomm reports). Alternatively, compile your own via AI Hub — see [COMPILING_NEW_MODELS.md](COMPILING_NEW_MODELS.md).

| Phone | Marketing | SoC code |
|---|---|---|
| Samsung Galaxy S26 series | 8 Elite Gen 5 | SM8850 |
| OnePlus 14 | 8 Elite Gen 5 | SM8850 |
| Xiaomi 16 | 8 Elite Gen 5 | SM8850 |
| (2026 flagships) | 8 Elite Gen 5 | SM8850 |

## Non-LLM but Hexagon-NPU-enabled apps on these chips

The same `libQnnHtpV{69,73,75,79,81}.so` stack powers:
- **Local Dream** ([xororz/local-dream](https://github.com/xororz/local-dream)) — Stable Diffusion 1.5 on v68+, SDXL on v75+
- **K9FxNa's VLM bundles** — SmolVLM-500M, InternVL3-1B, FastVLM-0.5B (all v73+)

## What's NOT supported

- **Older Snapdragon 8-series** (8 Gen 1 predecessors: 888, 870, 865) — Hexagon v68 and earlier. ExecuTorch supports v68 in source, but no public LLM `.pte` exists.
- **Snapdragon 7-series** — different Hexagon variants, mostly v66/v68. Possible in theory, no public artifacts.
- **MediaTek Dimensity APU** — different NPU architecture, would need MediaTek's own NeuroPilot SDK (out of scope for this repo).
- **Google Tensor (Pixel)** — uses Edge TPU, not Hexagon.
- **Apple A/M series** — Apple Neural Engine, not Hexagon.
- **Samsung Exynos** — Samsung NPU, not Hexagon (only Exynos variants of S22/S23 affected; QC variants work).

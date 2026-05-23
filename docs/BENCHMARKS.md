# Benchmarks

All measurements on **OnePlus 10 Pro NE2211** (Snapdragon 8 Gen 1, Hexagon v69, Adreno 730, 12 GB RAM, Android 16, OxygenOS).

## NPU vs CPU vs GPU on the same phone

| Backend | Stack | Model | Quant | Decode | Prefill | TTFT |
|---|---|---|---|---|---|---|
| **Hexagon v69 NPU** | ExecuTorch + QNN | Qwen3-0.6B | 16a8w | **31.3 tok/s** | **102.8 tok/s** | **107 ms** |
| CPU (8× Cortex) | llama.cpp | Llama-3.2-1B | Q4_0 | 12.0 tok/s | ~80 tok/s | ~600 ms |
| Adreno 730 GPU | llama.cpp OpenCL | Llama-3.2-1B | Q4_0 | 1.65 tok/s | n/a | 1282 ms |

**NPU is 19× faster than GPU, 2.5× faster than CPU.** GPU OpenCL on Adreno 730 is notably poor — a well-known issue specific to this generation.

## 5-prompt web-search bench on NPU (Qwen3-0.6B, no retrieval)

These are intentionally hard for a no-web 0.6B model — they require live data. Including them shows what a tiny NPU model can and can't do.

| QID | Prompt | NPU answer | Truth (May 2026) | Decode tok/s |
|---|---|---|---|---|
| W001 | What is the current price of Bitcoin in USD? | "$500-$1000/day" ❌ | ~$110k | 33.4 |
| W002 | What is Apples stock price today | "~$200" ⚠️ (close-ish) | ~$220-240 | 31.4 |
| W008 | Who won the latest NBA Finals | "Lakers (2023)" ❌ | OKC Thunder (2025) | 31.4 |
| W010 | What is the latest stable version of Python released | "3.10 (2021)" ❌ | 3.14 | 31.3 |
| W019 | Who is the current US president | "Donald Trump" ✅ | Trump (2025-) | 30.3 |

**Speed is rock-steady at ~31 tok/s.** Accuracy on live data is poor — as expected. Stable facts (US president) are answered correctly. For live data, add a retrieval layer (we recommend the same web-search heuristic used in Localyze.ai's "patched" variant).

## Power consumption

Not yet measured. Anecdotal: phone stays cool during inference (Hexagon NPU is the most power-efficient compute block on the SoC). Detailed measurement TBD.

## Methodology

```bash
# Per-prompt timing captured from qnn_llama_runner's built-in stats:
adb shell './qnn_llama_runner ... 2>&1 | grep "tokens/second\|Time to first"'
```

The runner reports:
- `Model Load Time` (cold-start, one-time)
- `Prompt evaluation` rate (tokens/sec for input encoding)
- `Generated N tokens` rate (decode tokens/sec — the main throughput number)
- `Time to first generated token` (TTFT, ms)

## Reproducibility

Run `scripts/benchmark.sh` after `scripts/install.sh`. Output is deterministic in structure; absolute tok/s will vary ±5% per run depending on:
- Thermal state (cold vs warm phone)
- Battery-saver mode (CPU governor may throttle even though we're on NPU — keep screen on, plug in charger)
- Other apps holding wakelocks

For publication-quality numbers, repeat 5× and report median.

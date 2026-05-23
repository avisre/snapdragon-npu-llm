#!/bin/bash
# Detect the Snapdragon SoC of the connected Android device.
# Maps to Hexagon NPU architecture and the matching K9FxNa HuggingFace repo.
# Outputs four lines: SOC_MODEL, HEXAGON_ARCH, K9FXNA_REPO, MARKETING_NAME

set -euo pipefail

DEVICE_SERIAL="${1:-}"
ADB_ARGS=()
[ -n "$DEVICE_SERIAL" ] && ADB_ARGS=(-s "$DEVICE_SERIAL")

if ! command -v adb >/dev/null 2>&1; then
    echo "ERROR: adb not installed. Install Android platform-tools first." >&2
    exit 2
fi

if ! adb "${ADB_ARGS[@]}" get-state >/dev/null 2>&1; then
    echo "ERROR: No device connected via ADB. Enable USB debugging and authorize this host." >&2
    exit 3
fi

SOC_MODEL=$(adb "${ADB_ARGS[@]}" shell getprop ro.soc.model 2>/dev/null | tr -d '\r')
SOC_MANUFACTURER=$(adb "${ADB_ARGS[@]}" shell getprop ro.soc.manufacturer 2>/dev/null | tr -d '\r')

if [ "$SOC_MANUFACTURER" != "QTI" ] && [ "$SOC_MANUFACTURER" != "Qualcomm" ]; then
    echo "ERROR: Device SoC is '$SOC_MANUFACTURER $SOC_MODEL', not Qualcomm. Hexagon NPU is Qualcomm-only." >&2
    exit 4
fi

case "$SOC_MODEL" in
    SM8450|sm8450|"")
        # Fallback: also check hardware string for older Android builds that don't set ro.soc.model
        HW=$(adb "${ADB_ARGS[@]}" shell getprop ro.hardware 2>/dev/null | tr -d '\r')
        case "$HW" in
            taro|kalama|pineapple|sun)
                # SD8G2/G3/Elite/EliteGen5 codenames — re-resolve below
                SOC_MODEL_FROM_HW=$(case "$HW" in
                    taro) echo SM8550;;
                    kalama) echo SM8550;;
                    pineapple) echo SM8650;;
                    sun) echo SM8750;;
                esac)
                SOC_MODEL="$SOC_MODEL_FROM_HW"
                ;;
        esac
        ;;
esac

case "$SOC_MODEL" in
    SM8450)
        HEXAGON_ARCH="v69"
        MARKETING_NAME="Snapdragon 8 Gen 1"
        K9FXNA_REPO="K9FxNa/Qwen3-0.6B-SM8450-Hybrid"
        SUPPORT_STATUS="verified-working"
        ;;
    SM8475)
        HEXAGON_ARCH="v69"
        MARKETING_NAME="Snapdragon 8+ Gen 1"
        K9FXNA_REPO="K9FxNa/Qwen3-0.6B-SM8450-Hybrid"
        SUPPORT_STATUS="works-via-SM8450-bundle"
        ;;
    SM8550)
        HEXAGON_ARCH="v73"
        MARKETING_NAME="Snapdragon 8 Gen 2"
        K9FXNA_REPO="K9FxNa/Qwen3-0.6B-SM8550-Hybrid"
        SUPPORT_STATUS="K9FxNa-verified"
        ;;
    SM8650)
        HEXAGON_ARCH="v75"
        MARKETING_NAME="Snapdragon 8 Gen 3"
        # K9FxNa's SM8550 bundle ships V75Skel so it loads on v75 too
        K9FXNA_REPO="K9FxNa/Qwen3-0.6B-SM8550-Hybrid"
        SUPPORT_STATUS="works-via-SM8550-bundle"
        ;;
    SM8750)
        HEXAGON_ARCH="v79"
        MARKETING_NAME="Snapdragon 8 Elite"
        K9FXNA_REPO="K9FxNa/Qwen3-0.6B-SM8550-Hybrid"
        SUPPORT_STATUS="works-via-SM8550-bundle"
        ;;
    SM8850)
        HEXAGON_ARCH="v81"
        MARKETING_NAME="Snapdragon 8 Elite Gen 5"
        K9FXNA_REPO=""  # No K9FxNa LLM bundle for v81 yet
        SUPPORT_STATUS="needs-AI-Hub-compile"
        ;;
    *)
        echo "ERROR: Unrecognized Qualcomm SoC: '$SOC_MODEL'." >&2
        echo "Known: SM8450, SM8475, SM8550, SM8650, SM8750, SM8850." >&2
        exit 5
        ;;
esac

# Machine-readable output (consumed by install.sh / run.sh)
echo "SOC_MODEL=$SOC_MODEL"
echo "HEXAGON_ARCH=$HEXAGON_ARCH"
echo "K9FXNA_REPO=$K9FXNA_REPO"
echo "MARKETING_NAME=$MARKETING_NAME"
echo "SUPPORT_STATUS=$SUPPORT_STATUS"

#!/usr/bin/env bash
shopt -s dotglob

TARGETDIR="$VSCODE_SRV_DIR/workspace"
LOGDIR="$VSCODE_SRV_DIR/workspace/logs"
GPU_LOG="$LOGDIR/gpu-startup.log"
OLLAMA_LOG="$LOGDIR/ollama.log"

# Check if in the passed arguments is specified to disable workspace through the option --disable-marketplace
for ARGUMENT in "$@"; do
    if [ "$ARGUMENT" == "--disable-marketplace" ] ; then
        export EXTENSIONS_GALLERY='{"serviceUrl": ""}'
    fi
    if [ "$ARGUMENT" == "--load-example" ] ; then
        if [ ! -f "$VSCODE_SRV_DIR/workspace/.vscode/.startup" ]; then
            find "$VSCODE_SRV_DIR/workspace" -mindepth 1 -maxdepth 1 ! -name "shared" -exec rm -rf {} +
            mkdir -p "$VSCODE_SRV_DIR/workspace/.vscode/"
            mkdir -p "$VSCODE_SRV_DIR/workspace/shared/"

            for MNT_ITEM in /mnt/*; do
                [ -e "$MNT_ITEM" ] || continue
                MNT_NAME="$(basename "$MNT_ITEM")"
                if [ ! -e "$VSCODE_SRV_DIR/workspace/shared/$MNT_NAME" ]; then
                    ln -s "$MNT_ITEM" "$VSCODE_SRV_DIR/workspace/shared/$MNT_NAME"
                fi
            done

            cp -R /example_project/* "$VSCODE_SRV_DIR/workspace"
            echo "[Persistent Only Feature]" > "$VSCODE_SRV_DIR/workspace/.vscode/.startup"
            echo "If your CrownLabs instance is persistent, delete this file if you want to reset the workspace on next startup." >> "$VSCODE_SRV_DIR/workspace/.vscode/.startup"
        fi
    fi
    if [ -d "$ARGUMENT" ] ; then
        TARGETDIR="$ARGUMENT"
    fi
done

mkdir -p "$LOGDIR"

# Emit a short diagnostic to understand whether the NVIDIA runtime exposed GPU devices
# and driver libraries inside the container.
if compgen -G "/dev/nvidia*" >/dev/null; then
    echo "NVIDIA devices detected: $(ls /dev/nvidia* 2>/dev/null | tr '\n' ' ')" | tee -a "$GPU_LOG" >&2
else
    echo "NVIDIA devices not detected under /dev/nvidia*." | tee -a "$GPU_LOG" >&2
fi

if command -v ldconfig >/dev/null 2>&1; then
    NVIDIA_LIBS="$(ldconfig -p 2>/dev/null | grep -E 'libcuda|libnvidia-ml' || true)"
    if [ -n "$NVIDIA_LIBS" ]; then
        echo "NVIDIA libraries detected by ldconfig:" | tee -a "$GPU_LOG" >&2
        echo "$NVIDIA_LIBS" | tee -a "$GPU_LOG" >&2
    else
        echo "NVIDIA libraries not detected by ldconfig." | tee -a "$GPU_LOG" >&2
    fi
fi

# Install Ollama if missing.
if ! command -v ollama >/dev/null 2>&1; then
    ARCH="$(uname -m)"
    if [ "$ARCH" = "x86_64" ] || [ "$ARCH" = "amd64" ]; then
        if command -v curl >/dev/null 2>&1; then
            curl -fsSL https://ollama.com/install.sh | sh
        elif command -v wget >/dev/null 2>&1; then
            wget -qO- https://ollama.com/install.sh | sh
        else
            echo "Warning: cannot install Ollama automatically (curl/wget not found)." >&2
        fi
    else
        echo "Info: skipping automatic Ollama installation on unsupported architecture: ${ARCH}." >&2
    fi
fi

# Start the local Ollama API for ComfyUI nodes that expect a server on localhost:11434.
if command -v ollama >/dev/null 2>&1; then
    export OLLAMA_HOST="${OLLAMA_HOST:-127.0.0.1:11434}"
    export OLLAMA_MODELS="${OLLAMA_MODELS:-$VSCODE_SRV_DIR/data/ollama/models}"
    export OLLAMA_DEBUG="${OLLAMA_DEBUG:-1}"
    export NVIDIA_VISIBLE_DEVICES="${NVIDIA_VISIBLE_DEVICES:-all}"
    export NVIDIA_DRIVER_CAPABILITIES="${NVIDIA_DRIVER_CAPABILITIES:-compute,utility}"
    mkdir -p "${OLLAMA_MODELS}"

    if ! ollama list >/dev/null 2>&1; then
        nohup ollama serve >>"$OLLAMA_LOG" 2>&1 &

        for _ in $(seq 1 30); do
            if ollama list >/dev/null 2>&1; then
                break
            fi
            sleep 1
        done
    fi
fi

exec \
code-server \
--disable-update-check \
--auth none \
--bind-addr 0.0.0.0:"${CROWNLABS_LISTEN_PORT}" \
--user-data-dir "$VSCODE_SRV_DIR/data" \
--extensions-dir "$VSCODE_SRV_DIR/extensions" \
--disable-telemetry \
"$TARGETDIR"

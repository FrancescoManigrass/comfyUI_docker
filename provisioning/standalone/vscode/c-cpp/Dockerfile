# syntax = edrevo/dockerfile-plus

# This stage can be used to compile locally the extension, and it can be useful with those releases which don't include a .vsix file
#FROM node:16 as builder

#ENV CPPTOOLS_VERSION=1.8.2
#RUN git clone https://github.com/microsoft/vscode-cpptools.git
#WORKDIR /vscode-cpptools/Extension
#RUN ls
#RUN git checkout tags/${CPPTOOLS_VERSION}
#RUN npm install -g vsce
#RUN touch LICENSE.txt
#RUN vsce package --yarn

# Include base Dockerfile using dockerfile-plus
INCLUDE+ ./base/Dockerfile

ENV SUDO_FORCE_REMOVE yes
ENV CPPTOOLS_VERSION=v1.12.4
ARG TARGETARCH
ARG COMFYUI_REPO=https://github.com/comfyanonymous/ComfyUI.git
ARG COMFYUI_REF=master
ARG PYTORCH_VERSION=2.6.0
ARG TORCHVISION_VERSION=0.21.0
ARG TORCHAUDIO_VERSION=2.6.0
ARG PYTORCH_WHL_INDEX=https://download.pytorch.org/whl/cu124

COPY ./c-cpp/settings.json ${VSCODE_SRV_DIR}/data/User/settings.json

# Install required packages, including Python runtime used by ComfyUI.
RUN apt-get -o Acquire::Retries=5 -o Acquire::ForceIPv4=true update && apt-get install -y build-essential cmake gdb curl python3 python3-pip python-is-python3

# This line can be used to retrieve the locally compiled package from the building stage
#COPY --from=builder /vscode-cpptools/Extension/cpptools-${CPPTOOLS_VERSION}-main.vsix ./cpptools-linux.vsix

# Download the architecture-specific c-cpp vscode extension package.
RUN case "${TARGETARCH}" in \
        amd64) CPPTOOLS_VSIX="cpptools-linux.vsix" ;; \
        arm64) CPPTOOLS_VSIX="cpptools-linux-aarch64.vsix" ;; \
        *) echo "Unsupported TARGETARCH: ${TARGETARCH}" >&2; exit 1 ;; \
    esac && \
    curl -fsSL "https://github.com/microsoft/vscode-cpptools/releases/download/${CPPTOOLS_VERSION}/${CPPTOOLS_VSIX}" -o ./cpptools-linux.vsix && \
    git clone --depth 1 --branch "${COMFYUI_REF}" "${COMFYUI_REPO}" /tmp/ComfyUI && \
    rm -rf /example_project/* && \
    cp -a /tmp/ComfyUI/. /example_project/ && \
    { \
        printf '%s\n' \
            "--index-url ${PYTORCH_WHL_INDEX}" \
            "--extra-index-url https://pypi.org/simple" \
            "torch==${PYTORCH_VERSION}" \
            "torchvision==${TORCHVISION_VERSION}" \
            "torchaudio==${TORCHAUDIO_VERSION}"; \
        grep -Ev '^(torch|torchvision|torchaudio)([[:space:]=<>!~]|$)' /example_project/requirements.txt; \
    } > /example_project/requirements.txt.patched && \
    mv /example_project/requirements.txt.patched /example_project/requirements.txt && \
    rm -rf /tmp/ComfyUI && \
    apt-get clean && \
    apt-get remove --autoremove --purge -y sudo apt --allow-remove-essential

# Setup permissions
RUN chown -R $USER:$USER ${VSCODE_SRV_DIR} && \
    chown -R $USER:$USER /example_project && \
    chown $USER:$USER cpptools-linux.vsix && \
    chmod 400 cpptools-linux.vsix

USER $USER

# Install extensions
RUN code-server --extensions-dir ${VSCODE_SRV_DIR}/extensions --install-extension cpptools-linux.vsix && \
    code-server --extensions-dir ${VSCODE_SRV_DIR}/extensions --install-extension formulahendry.code-runner
ENTRYPOINT [ "/start.sh" ]

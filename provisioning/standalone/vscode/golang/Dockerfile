# syntax = edrevo/dockerfile-plus

INCLUDE+ ./base/Dockerfile

ENV SUDO_FORCE_REMOVE yes
ENV GOPATH=${VSCODE_SRV_DIR}/go
ARG TARGETARCH

COPY ./golang/project/main.go /example_project/main.go
COPY ./golang/project/go.mod /example_project/go.mod
COPY ./golang/settings.json ${VSCODE_SRV_DIR}/data/User/settings.json

# Install required packages
RUN apt-get update && \
    apt-get install -y gcc wget

# Download and install golang and required tools
ADD https://raw.githubusercontent.com/golangci/golangci-lint/master/install.sh install.sh
RUN case "${TARGETARCH}" in \
        amd64) GO_ARCH="amd64" ;; \
        arm64) GO_ARCH="arm64" ;; \
        *) echo "Unsupported TARGETARCH: ${TARGETARCH}" >&2; exit 1 ;; \
    esac && \
    wget -O /usr/local/go.tar.gz "https://go.dev/dl/go1.19.linux-${GO_ARCH}.tar.gz" && \
    tar -xzf /usr/local/go.tar.gz -C /usr/local && \
    echo 'export PATH=$PATH:/usr/local/go/bin'>>/root/.bashrc && \
    echo 'export PATH=$PATH:'"${VSCODE_SRV_DIR}"'/go/bin'>>/root/.bashrc && \
    echo 'export GOPATH='"${VSCODE_SRV_DIR}"'/go'>>/root/.bashrc && \
    rm /usr/local/go.tar.gz && \
    /usr/local/go/bin/go install golang.org/x/tools/gopls@latest && \
    /usr/local/go/bin/go install github.com/uudashr/gopkgs/v2/cmd/gopkgs@latest && \
    /usr/local/go/bin/go install github.com/ramya-rao-a/go-outline@latest && \
    /usr/local/go/bin/go install github.com/go-delve/delve/cmd/dlv@latest && \
    /usr/local/go/bin/go install honnef.co/go/tools/cmd/staticcheck@latest && \
    /usr/local/go/bin/go env GOPATH && \
    cp ${VSCODE_SRV_DIR}/go/bin/dlv ${VSCODE_SRV_DIR}/go/bin/dlv-dap && \
    /bin/bash ./install.sh -b $(/usr/local/go/bin/go env GOPATH)/bin v1.49.0 && \
    rm install.sh

# Remove apt and useless/dangerous packages
RUN apt-get clean && \
    apt-get --autoremove purge -y apt wget sudo --allow-remove-essential

# Install extensions
RUN code-server --extensions-dir ${VSCODE_SRV_DIR}/extensions --install-extension golang.Go && \
    code-server --extensions-dir ${VSCODE_SRV_DIR}/extensions --install-extension formulahendry.code-runner

# Setup permissions
RUN chown -R ${USER}:${USER} ${VSCODE_SRV_DIR} && \
    chown -R ${USER}:${USER} /example_project

USER ${USER}
ENTRYPOINT [ "/start.sh" ]

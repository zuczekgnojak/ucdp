FROM ubuntu:24.04

ENV DOTNET_CLI_TELEMETRY_OPTOUT=1

ARG DEBIAN_FRONTEND=noninteractive
ARG USER_NAME=ue
ARG USER_UID=1000

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    gnupg \
    git \
    build-essential \
    make \
    libicu74 \
    libssl3 \
    tar \
    gzip \
    xz-utils \
    xdg-user-dirs \
    xdg-utils \
    && rm -rf /var/lib/apt/lists/*

RUN <<EOF
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
EOF

COPY <<EOF /etc/apt/sources.list.d/docker.sources
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: noble
Components: stable
Architectures: amd64
Signed-By: /etc/apt/keyrings/docker.asc
EOF

RUN apt-get update \
    && apt-get install -y --no-install-recommends docker-ce-cli docker-buildx-plugin docker-compose-plugin \
    && rm -rf /var/lib/apt/lists/*

RUN userdel -r ubuntu \
    && useradd -m -U --uid ${USER_UID} -s /bin/bash ${USER_NAME}

USER ${USER_NAME}
RUN mkdir -p ~/UnrealEngine ~/Projects

ENV PATH="~/UnrealEngine/Engine/Binaries/ThirdParty/DotNet/10.0/linux-x64:${PATH}"

WORKDIR /home/${USER_NAME}/UnrealEngine

FROM ubuntu:24.04

ARG DEBIAN_FRONTEND=noninteractive
ARG USER_NAME=ue
ARG USER_UID=1000

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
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

RUN userdel -r ubuntu \
    && useradd -m -U --uid ${USER_UID} -s /bin/bash ${USER_NAME}

USER ${USER_NAME}
RUN mkdir -p ~/workspace/UnrealEngine ~/workspace/Projects
WORKDIR /home/${USER_NAME}/workspace/UnrealEngine

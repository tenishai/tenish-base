# Three images for tenish services, stacked on shared stages. Every service that builds on
# the same published tag shares its layers, so a host downloads them once.
#   base   Python, current Debian patches, tini, curl
#   tools  base + git, gh, and upstream kubectl
#   gcp    base + git, gh, gcloud, the GKE auth plugin, and Google's kubectl
# gcp shares the git and gh layer with tools (stage `vcs`) but not its kubectl.
# Debian packages are upgraded only in base. Bump APT_REFRESH (the build script passes
# the date) to pick up new patches when the Python digest hasn't moved.
ARG PYTHON=python:3.14-slim@sha256:6d1ef73b35eb9aa9e2e268517bc82e2e8ec7a74dbac397b46c70b020331084d0
ARG GCLOUD_VERSION=595.0.0
ARG GCLOUD_DIGEST=sha256:74c6a109e6c1ddadb71e9374bb05daa40da8db408d9bd64132c804bf2c210dcc

FROM ${PYTHON} AS base
ARG APT_REFRESH=unset
RUN echo "apt refresh: ${APT_REFRESH}" \
 && apt-get update \
 && apt-get upgrade -y --no-install-recommends \
 && apt-get install -y --no-install-recommends ca-certificates curl tini \
 && rm -rf /var/lib/apt/lists/*
ENV PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1 PIP_DISABLE_PIP_VERSION_CHECK=1

FROM base AS vcs
ARG TARGETARCH
ARG GH_VERSION=2.108.0
ARG GH_SHA256_AMD64=09e70fd99387e52be0194131aafbac111d3404970ccc0a936f77654bba5f691e
ARG GH_SHA256_ARM64=46bb1b078dc84ce817b6a14dc1eeb3e1d7c7e6c16f61a84b73ed8a2f4466df02
RUN set -eu; \
    arch="${TARGETARCH:-$(dpkg --print-architecture)}"; \
    case "$arch" in \
      amd64) gh_sum=$GH_SHA256_AMD64 ;; \
      arm64) gh_sum=$GH_SHA256_ARM64 ;; \
      *) echo "no pinned gh for $arch" >&2; exit 1 ;; \
    esac; \
    apt-get update; \
    apt-get install -y --no-install-recommends git; \
    rm -rf /var/lib/apt/lists/*; \
    curl -fsSLo /tmp/gh.tgz "https://github.com/cli/cli/releases/download/v${GH_VERSION}/gh_${GH_VERSION}_linux_${arch}.tar.gz"; \
    echo "$gh_sum  /tmp/gh.tgz" | sha256sum -c -; \
    tar -xzf /tmp/gh.tgz -C /tmp; \
    install -m 0755 "/tmp/gh_${GH_VERSION}_linux_${arch}/bin/gh" /usr/local/bin/gh; \
    rm -rf /tmp/gh.tgz "/tmp/gh_${GH_VERSION}_linux_${arch}"; \
    git --version; gh --version

FROM vcs AS tools
ARG TARGETARCH
ARG KUBECTL_VERSION=1.36.8
ARG KUBECTL_SHA256_AMD64=ce77dd448bc306a1dee7b5913fa805b2dd1d6039340b8032b17be1b1c0c79f4d
ARG KUBECTL_SHA256_ARM64=3ad73beb978d0457a1f5368c79dd8bbc0b2205bce24ed74c7a14c305bb7b7beb
RUN set -eu; \
    arch="${TARGETARCH:-$(dpkg --print-architecture)}"; \
    case "$arch" in \
      amd64) k_sum=$KUBECTL_SHA256_AMD64 ;; \
      arm64) k_sum=$KUBECTL_SHA256_ARM64 ;; \
      *) echo "no pinned kubectl for $arch" >&2; exit 1 ;; \
    esac; \
    curl -fsSLo /usr/local/bin/kubectl "https://dl.k8s.io/release/v${KUBECTL_VERSION}/bin/linux/${arch}/kubectl"; \
    echo "$k_sum  /usr/local/bin/kubectl" | sha256sum -c -; \
    chmod 0755 /usr/local/bin/kubectl; \
    kubectl version --client

# Google's image keeps the SDK at the same path as the apt package and is about 400 MB
# smaller unpacked (tenishai/kobo issue 639). It has no kubectl or GKE auth
# plugin, so those come from the apt repository at the same version.
FROM gcr.io/google.com/cloudsdktool/google-cloud-cli:${GCLOUD_VERSION}-stable@${GCLOUD_DIGEST} AS gcloud

# Google's kubectl is a dispatcher: it runs the bundled kubectl.1.N that matches the
# cluster. That covers every GKE version the SDK supports, for about 125 MB compressed.
FROM base AS gke-tools
ARG GCLOUD_VERSION
RUN set -eu; \
    apt-get update; apt-get install -y --no-install-recommends gnupg; \
    curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg | gpg --dearmor -o /usr/share/keyrings/cloud.google.gpg; \
    echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" > /etc/apt/sources.list.d/google-cloud-sdk.list; \
    apt-get update; cd /tmp; \
    apt-get download "google-cloud-cli-gke-gcloud-auth-plugin=${GCLOUD_VERSION}-0" "kubectl=1:${GCLOUD_VERSION}-0"; \
    dpkg -x kubectl_*.deb /kubectl; \
    dpkg -x google-cloud-cli-gke-gcloud-auth-plugin_*.deb /plugin; \
    install -D -m 0755 "$(find /plugin -type f -name gke-gcloud-auth-plugin | head -1)" /out/gke-gcloud-auth-plugin

FROM vcs AS gcp
COPY --from=gcloud /usr/lib/google-cloud-sdk /usr/lib/google-cloud-sdk
COPY --from=gke-tools /kubectl/usr/lib/google-cloud-sdk /usr/lib/google-cloud-sdk
COPY --from=gke-tools /out/gke-gcloud-auth-plugin /usr/local/bin/gke-gcloud-auth-plugin
ENV PATH=/usr/lib/google-cloud-sdk/bin:$PATH USE_GKE_GCLOUD_AUTH_PLUGIN=True
RUN gcloud --version && gke-gcloud-auth-plugin --version && kubectl version --client

#!/usr/bin/env bash
# check.sh <base|tools|gcp> <image>: the image runs and carries what it promises.
set -euo pipefail
kind=$1 image=$2
run() { docker run --rm --network none "$image" sh -c "$1"; }
run 'python -c "import sys; assert sys.version_info[:2] == (3, 14), sys.version" && tini --version && curl --version | head -1'
[ "$kind" = base ] && { run '! command -v git && ! command -v kubectl && ! command -v gcloud'; exit 0; }
run 'git --version && gh --version | head -1 && kubectl version --client | head -1'
# tools has upstream kubectl; gcp has only Google's, with a binary per cluster version.
[ "$kind" = tools ] && { run '! command -v gcloud && ! kubectl version --client | grep -q dispatcher'; exit 0; }
run 'kubectl version --client | grep dispatcher && ls /usr/lib/google-cloud-sdk/bin/kubectl.1.* && ! test -e /usr/local/bin/kubectl'
run 'gcloud --version | head -1 && gke-gcloud-auth-plugin --version && command -v docker-credential-gcloud'

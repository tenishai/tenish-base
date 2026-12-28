# One bake builds all three images from one build graph, so tools and gcp are pushed on
# the exact base layers that base was pushed with, and share the git and gh layer.
variable "TAG" { default = "dev" }
variable "SHA" { default = "dev" }
variable "APT_REFRESH" { default = "unset" }
variable "REGISTRY" { default = "ghcr.io/tenishai" }

group "default" { targets = ["base", "tools", "gcp"] }

target "_all" {
  platforms = ["linux/amd64", "linux/arm64"]
  args      = { APT_REFRESH = APT_REFRESH }
  labels    = { "org.opencontainers.image.source" = "https://github.com/tenishai/tenish-base" }
}
target "base" {
  inherits = ["_all"]
  target   = "base"
  tags     = ["${REGISTRY}/tenish-base:${TAG}", "${REGISTRY}/tenish-base:${SHA}", "${REGISTRY}/tenish-base:py314"]
}
target "tools" {
  inherits = ["_all"]
  target   = "tools"
  tags     = ["${REGISTRY}/tenish-base-tools:${TAG}", "${REGISTRY}/tenish-base-tools:${SHA}", "${REGISTRY}/tenish-base-tools:py314"]
}
target "gcp" {
  inherits = ["_all"]
  target   = "gcp"
  tags     = ["${REGISTRY}/tenish-base-gcp:${TAG}", "${REGISTRY}/tenish-base-gcp:${SHA}", "${REGISTRY}/tenish-base-gcp:py314"]
}

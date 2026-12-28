# tenish-base

Three stacked container images that tenish services build on. A host that runs several of
them downloads the shared layers once.

| Image | Adds | For |
|---|---|---|
| `ghcr.io/tenishai/tenish-base` | Python 3.14, current Debian patches, tini, curl | techne, cabal, liminal, bab, daedalus |
| `ghcr.io/tenishai/tenish-base-tools` | git, gh, kubectl | ergon, bento, and anything that needs those tools |
| `ghcr.io/tenishai/tenish-base-gcp` | gcloud, the GKE auth plugin | gojira, kobo |

## Using it

Pin a tag and digest, and drop the service's own `apt-get upgrade`:

```dockerfile
FROM ghcr.io/tenishai/tenish-base:<YYYYMMDD-sha>@sha256:<digest>
```

Services share layers only when they pin the same build, so move the pins together.
A service that upgrades Debian packages itself gets its own copy of them and saves less.

## Updating

The images rebuild every Monday with new Debian patches. They are built, checked and
scanned on native amd64 and arm64 runners before both architectures are pushed (the pushed
arm64 images are rebuilt under QEMU). Versions and checksums are at the top of each stage in the
`Dockerfile`.

## Building locally

```bash
docker build --target tools -t tenish-base-tools:dev .
./check.sh tools tenish-base-tools:dev
```

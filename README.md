# tenish-base

Three container images that tenish services build on. A host that runs several of
them downloads the shared layers once.

| Image | Adds | For |
|---|---|---|
| `ghcr.io/tenishai/tenish-base` | Python 3.14, current Debian patches, tini, curl | techne, cabal, bab, daedalus |
| `ghcr.io/tenishai/tenish-base-tools` | git, gh, upstream kubectl | ergon, bento, and anything that needs those tools |
| `ghcr.io/tenishai/tenish-base-gcp` | git, gh, gcloud, the GKE auth plugin, Google's kubectl | gojira, kobo |

`tools` and `gcp` both build on `base` and share its layers and the git and gh layer.

## Which kubectl

Every image uses upstream kubectl 1.36.8, the version pinned in the `tools` stage, except
`gcp`. A service on `base` that needs kubectl but not git or gh installs that same version.

`gcp` carries the kubectl from Google's Cloud SDK instead, at the pinned gcloud version. It
picks one of several bundled versions to match the cluster it talks to.

## Using it

Pin `py314` with a digest, and drop the service's own `apt-get upgrade`:

```dockerfile
FROM ghcr.io/tenishai/tenish-base:py314@sha256:<digest>
```

`py314` always points at the newest build, and the digest fixes the one you get. Add the
`docker` ecosystem to the service's `.github/dependabot.yml` and Dependabot opens a pull
request when the digest is behind. Two things matter for that:

- Write the image in the `FROM` line. Dependabot may not read it out of an `ARG`.
- Use `py314`, not a dated tag. Dependabot reads a dated tag as a version number. `py314`
  doesn't look like one, so it only compares digests.

Each build also has a `<YYYYMMDD>-<sha>` tag that no later build takes, for finding it again.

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

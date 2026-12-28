# Contributing

Open a pull request against `main`. CI builds the three images on amd64 and arm64, runs
`check.sh` on each, and scans them. Nothing is published from a pull request.

To change a tool's version, change its version and its checksums (or digest) together in
the `Dockerfile`. A new entry in `.grype.yaml` needs its reason beside it.

## Developer Certificate of Origin

Sign off each commit with `git commit -s`. The sign-off says you wrote the change or have
the right to submit it under this repository's licence, as set out in the
[Developer Certificate of Origin](https://developercertificate.org/). To add a missing
sign-off to your branch, run `git rebase --signoff main` and force-push the branch.

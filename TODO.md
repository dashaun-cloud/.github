# TODO

## `slsa-maven-release.yml` (v1.1)

- [ ] Feed the already-built executable JAR directly into `pack build --path` when `build-oci-image: true` so Paketo packages the exact verified/attested JAR instead of compiling from source a second time over Tailscale.

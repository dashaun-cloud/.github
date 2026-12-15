# dashaun-cloud/.github

Organization profile for [github.com/dashaun-cloud](https://github.com/dashaun-cloud), the automation behind [dashaun.cloud](https://dashaun.cloud).

- `profile/README.md` is the page shown on the organization profile.
- `profile/*.svg` are the banner and topology diagram in light and dark variants, built by `scripts/build-svgs.sh` from the dashaun.cloud design tokens and `topology.json`. They embed IBM Plex Sans (SIL Open Font License, see `OFL-IBM-Plex.txt`) because GitHub's image proxy blocks external fonts.

To rebuild after the lab changes, run `./scripts/build-svgs.sh` with the `jbake-sources` checkout next to this repository (or set `SITE`).

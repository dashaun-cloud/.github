# dashaun-cloud/.github

Organization profile for [github.com/dashaun-cloud](https://github.com/dashaun-cloud), the automation behind [dashaun.cloud](https://dashaun.cloud).

- `profile/README.md` is the page shown on the organization profile.
- `profile/*.svg` are the banner and topology diagram in light and dark variants, built by `scripts/build-svgs.sh` from the dashaun.cloud design tokens and `topology.json`. They embed IBM Plex Sans (SIL Open Font License, see `OFL-IBM-Plex.txt`) because GitHub's image proxy blocks external fonts.

To rebuild after the lab changes, run `./scripts/build-svgs.sh` with the `jbake-sources` checkout next to this repository (or set `SITE`).

## Reusable workflows

- `.github/workflows/slsa-maven-release.yml` builds, attests, and publishes a release (SLSA Build Level 3). The JAR goes to tetsube Nexus, and the public GitHub Release carries the SBOM, VEX, provenance bundle, and `SHA256SUMS`.
- `.github/workflows/cf-deploy-verified.yml` deploys a release to Cloud Foundry with no human in the loop, so agents can ship. Every gate is automated and fails closed:
  1. `verify` (no CF credentials) checks `SHA256SUMS`, fetches the JAR from Nexus, verifies provenance and SBOM attestations pinned to the signer workflow, the calling repository, and `refs/tags/<tag>`, and compares the embedded SBOM with the public one.
  2. `review` (Dependency-Track key only) blocks the deploy on unsuppressed findings at or above `fail-on` (default `critical`), on FAIL policy violations, or when Dependency-Track has not analyzed the latest SBOM upload within `dtrack-wait-seconds`. To unblock a false positive, record a VEX analysis in Dependency-Track; the review honors suppressions.
  3. `deploy` pushes that same JAR with `--strategy rolling` and the manifest from the release tag, then checks `health-path` on the app's route. If the push or the health check fails, it cancels the deployment and rolls back to the previously deployed revision. It labels the app with the release tag and annotates it with the JAR digest and run URL.
  4. `report` always emits a Chronicle `LAUNCH` event: `DEPLOYED` (public) or `DEPLOY_BLOCKED`, `DEPLOY_FAILED`, `ROLLED_BACK` (`GITHUB_AUTH`).

Calling the deploy workflow from an app repository, both automatically after each successful release and on demand (`gh workflow run deploy -f tag=v1.2.3`, which is how agents redeploy or roll forward):

```yaml
name: deploy
on:
  workflow_run:
    workflows: [release]
    types: [completed]
  workflow_dispatch:
    inputs:
      tag:
        description: "Release tag to deploy"
        required: true
        type: string
permissions: {}
jobs:
  deploy:
    if: ${{ github.event_name == 'workflow_dispatch' || (github.event.workflow_run.conclusion == 'success' && startsWith(github.event.workflow_run.head_branch, 'v')) }}
    uses: dashaun-cloud/.github/.github/workflows/cf-deploy-verified.yml@v1.3
    permissions:
      contents: read
      attestations: read
    with:
      tag: ${{ inputs.tag || github.event.workflow_run.head_branch }}
      environment: production
      foundation: tetsube
      cf-org: <org>
      cf-space: <space>
    secrets: inherit
```

Setup per app repository: create the GitHub Environment named by `environment` without required reviewers (it scopes the CF secrets and records deployment history), and give it `CF_API` plus either `CF_CLIENT_ID`/`CF_CLIENT_SECRET` (a UAA client scoped to the target space, preferred) or `CF_USERNAME`/`CF_PASSWORD`. `DTRACK_API_KEY` needs `VIEW_PORTFOLIO` and `VIEW_VULNERABILITY` in addition to the upload permissions the release uses. `CHRONICLE_API_URL` and `CHRONICLE_API_KEY` are repository or org secrets. The app name defaults to the Maven artifactId and must match an app in the manifest. For a CF API only reachable over Tailscale, set `cf-via-tailnet: true` and allow `tag:ci` to reach it in the tailnet ACL.

# dashaun-cloud/.github

Organization profile for [github.com/dashaun-cloud](https://github.com/dashaun-cloud), the automation behind [dashaun.cloud](https://dashaun.cloud).

- `profile/README.md` is the page shown on the organization profile.
- `profile/*.svg` are the banner and topology diagram in light and dark variants, built by `scripts/build-svgs.sh` from the dashaun.cloud design tokens and `topology.json`. They embed IBM Plex Sans (SIL Open Font License, see `OFL-IBM-Plex.txt`) because GitHub's image proxy blocks external fonts.

To rebuild after the lab changes, run `./scripts/build-svgs.sh` with the `jbake-sources` checkout next to this repository (or set `SITE`).

## Software Factory status

Advisor Loop proposes Spring upgrades. Advisor Verify tests changes against their current target in temporary Cloud Foundry deployments. Advisor Promote evaluates tested GitHub pull requests and is the sole release tagger for managed application repositories. After a successful tagged release, each onboarded repository calls the workflow for its production platform.

- **Running:** Chronicle deploys through the Cloud Foundry workflow. Advisor Cloud has deployed through the Docker Compose workflow. Both use signed release artifacts and Dependency-Track review.
- **In progress:** Confirming the SSO edge rollout through the Compose workflow, improving review evidence, and onboarding production deploy callers in the other managed GitHub organizations.
- **Roadmap:** Turn Dependency-Track findings into issues and targeted remediation proposals.

See [Advisor Cloud](https://github.com/dashaun-cloud/advisor-cloud) and the [Software Factory walkthrough](https://dashaun.cloud/software-factory.html).

## Fleet inventory

[`fleet.yaml`](fleet.yaml) is the central inventory of Java repositories in `dashaun-group`, `dashaun-ai`, and `dashaun-cloud`. Each entry records the deployment target (`cloud-foundry`, `compose`, `host`, `cli`, or `library`), the deployment settings, and whether release, deploy, Dependency-Track, and SonarQube automation is active, pending, or blocked. Update it when a repository is onboarded or its target changes.

## Reusable workflows

- `.github/workflows/slsa-maven-release.yml` builds, attests, and publishes a release (SLSA Build Level 3). The JAR goes to tetsube Nexus, and the public GitHub Release carries the SBOM, VEX, provenance bundle, and `SHA256SUMS`.
- `.github/workflows/sonar-analysis.yml` runs informational SonarQube analysis on the default branch over Tailscale. It is not a merge gate; SonarQube Community Build has no native pull request or branch analysis. It needs `SONAR_TOKEN`, the Tailscale OAuth secrets, and a tailnet policy grant from `tag:ci` to `tetsube:9000`.
- `.github/workflows/cf-deploy-verified.yml` deploys a release to Cloud Foundry with no human in the loop, so agents can ship. Every gate is automated and fails closed:
  1. `verify` (no CF credentials) checks `SHA256SUMS`, fetches the JAR from Nexus, verifies provenance and SBOM attestations pinned to the signer workflow, the calling repository, and `refs/tags/<tag>`, compares the embedded SBOM with the public one, and detects the target Java baseline from the class-file version of the app's classes.
  2. `review` (Dependency-Track key only) applies a graduated gate keyed on that Java baseline. Java 25 and newer block on high and critical, 21 to 24 block on critical, 17 to 20 are report-only (counts recorded, severity never blocks), and 16 and older get a free pass (counts recorded, nothing blocks). Dependency-Track policy FAIL violations block in every tier except the free pass. An explicit `fail-on` input overrides the tier. The deploy is also blocked when Dependency-Track has not analyzed the latest SBOM upload within `dtrack-wait-seconds`. To unblock a false positive, record a VEX analysis in Dependency-Track; the review honors suppressions. Findings are collected with bounded pagination keyed on the `X-Total-Count` header and de-duplicated, so a portfolio larger than one page is reviewed in full. Critical and high counts are recorded in the step summary and the Chronicle event so the burn-down is visible as baselines are raised.
  3. `deploy` pushes that same JAR with `--strategy rolling` and the manifest from the release tag, then checks `health-path` on the app's first public route. An app with only internal routes must have `health-check-type: http` in its manifest, and the platform's own check decides. If the push or the health check fails, it cancels the deployment and rolls back to the previously deployed revision. It labels the app with the release tag and annotates it with the JAR digest and run URL.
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
    uses: dashaun-cloud/.github/.github/workflows/cf-deploy-verified.yml@v1.8
    permissions:
      contents: read
      attestations: read
    with:
      tag: ${{ inputs.tag || github.event.workflow_run.head_branch }}
      environment: production
      foundation: tetsube
    secrets: inherit
```

`github.com/<org>/<repo>` deploys to `cf target -o <org> -s prod`. Set `cf-org` or `cf-space` only for an exception. The org and space must exist on the foundation. `secrets: inherit` works only inside the `dashaun-cloud` organization, so callers in other organizations pass each secret by name.

Setup per app repository: create the GitHub Environment named by `environment` without required reviewers (it scopes the CF secrets and records deployment history), and give it `CF_API` plus either `CF_CLIENT_ID`/`CF_CLIENT_SECRET` (a UAA client scoped to the target space, preferred) or `CF_USERNAME`/`CF_PASSWORD`. `DTRACK_API_KEY` needs `VIEW_PORTFOLIO` and `VIEW_VULNERABILITY` in addition to the upload permissions the release uses. `CHRONICLE_API_URL` and `CHRONICLE_API_KEY` are repository or org secrets. The app name defaults to the Maven artifactId and must match an app in the manifest. For a CF API only reachable over Tailscale, set `cf-via-tailnet: true` and allow `tag:ci` to reach it in the tailnet ACL.

### Docker Compose hosts

- `.github/workflows/compose-deploy-verified.yml` is the counterpart of `cf-deploy-verified.yml` for apps that run under Docker Compose on a tailnet host, such as `sso-edge` on tetsube and `advisor-cloud` on kintsugi. The release must set `build-oci-image: true`.
  1. `verify` checks the public release as above, resolves the GHCR image for the release version to a digest, checks its platform, and verifies that digest's provenance, pinned to the signer workflow, the calling repository, and `refs/tags/<tag>`.
  2. `review` is the same Dependency-Track review.
  3. `deploy` joins the tailnet and runs the host's `compose-deploy` command over SSH with the verified digest. The host pulls exactly that digest, sets the service's image variable in `.env`, recreates only that service, and runs its health check. If the check fails or the container restarts within the settle window, it restores the previous image.
  4. `report` emits the same Chronicle events.

The release workflow takes two inputs for these images. `build-runner: ubuntu-24.04-arm` builds an arm64 image, and `oci-build-command` replaces `pack build` with a repository command (for example `spring-boot:build-image` with extra buildpacks) that must produce `$IMAGE`. For such a command, the workflow (from `v1.6`) switches Docker to the overlay2 image store first, because `spring-boot:build-image` cannot export from the containerd store that GitHub's runners use by default.

Caller:

```yaml
    uses: dashaun-cloud/.github/.github/workflows/compose-deploy-verified.yml@v1.4
    permissions:
      contents: read
      attestations: read
      packages: read
    with:
      tag: ${{ inputs.tag || github.event.workflow_run.head_branch }}
      host: <tailnet IP>
      ssh-user: <host account>
      platform: linux/arm64
    secrets: inherit
```

Setup per host and app:

1. Install [`scripts/compose-deploy`](scripts/compose-deploy) as `~/.local/bin/compose-deploy` on the host. Its header documents the config.
2. Write `~/.config/compose-deploy/<app>.conf` with `COMPOSE_DIR`, `SERVICE`, `IMAGE_VAR`, `IMAGE_REPO`, `PLATFORM`, and a `HEALTH_CMD`. Make the service's `image:` read `${IMAGE_VAR:-<current image>}`.
3. Generate an ed25519 key pair for the app. Add the public key to the host account's `~/.ssh/authorized_keys` as `command="$HOME/.local/bin/compose-deploy --only <app>",from="100.64.0.0/10",restrict ssh-ed25519 ...`. The key can then run only deploys of that app, from the tailnet, with no shell, PTY, or forwarding.
4. In the app repository's `production` environment, set `DEPLOY_SSH_KEY` to the private key and `DEPLOY_SSH_KNOWN_HOSTS` to `ssh-keyscan -t ed25519 <tailnet IP>` (compare the fingerprint with the host's `/etc/ssh/ssh_host_ed25519_key.pub`).
5. Allow `tag:ci` to reach `<host>:22` in the tailnet policy.

### SonarQube analysis

`.github/workflows/sonar-analysis.yml` runs `mvn verify sonar:sonar` against the tailnet-only SonarQube instance on `tetsube`. The workflow is informational: it reports results from the default branch and does not block merges or releases. Set `project-key` to the SonarQube project key (it defaults to the repository name) and `java-version` to the JDK the project builds with.

Caller:

```yaml
name: sonar
on:
  push:
    branches: [main]
  workflow_dispatch:
permissions: {}
jobs:
  sonar:
    uses: dashaun-cloud/.github/.github/workflows/sonar-analysis.yml@v1.9
    permissions:
      contents: read
    with:
      project-key: api-gateway
      java-version: "17"
    secrets: inherit
```

Callers outside `dashaun-cloud` pass `TS_OAUTH_CLIENT_ID`, `TS_OAUTH_SECRET`, `NEXUS_URL`, and `SONAR_TOKEN` by name. Before the first run, allow `tag:ci` to reach `tetsube:9000` in the tailnet policy and store `SONAR_TOKEN` as an organization or repository secret.

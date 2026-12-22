# AGENTS.md — `dashaun-cloud` Engineering & Software Factory Standards

This repository is part of the `dashaun-cloud` **Software Factory** — a live, self-reporting, multi-foundation Spring Boot & Cloud Foundry fleet. All coding agents, automation loops, and contributors must follow the conventions below.

---

## 1. Platform & Stack Baseline
- **Runtime:** Java 25 (with `BP_JAVA_VERSION: 25` on Cloud Foundry)
- **Framework:** Spring Boot 4.2.x (unless explicitly pinned as a legacy/canary test repo)
- **Architecture:** Prefer **Spring Modulith** (`2.2.x`) over unnecessary microservices. Keep module boundaries strict (`@ApplicationModule`), verified with `ApplicationModules.of(...).verify()` in `ModularityTests`.
- **Deployment Target:** Cloud Foundry (`manifest.yml` at repo root, `memory: 1G` default, graceful shutdown enabled, zero-downtime rolling deploys).
- **Build Tool:** Maven (preferred) or Gradle with reproducible wrapper committed (`./mvnw` / `./gradlew`).

---

## 2. Mandatory SBOM Generation (CycloneDX)
Every release build **must** generate a CycloneDX JSON SBOM embedded inside the JAR at `META-INF/sbom/application.cdx.json` so Spring Boot Actuator can expose it and CI can archive it.

- **Maven (`pom.xml`):**
  ```xml
  <plugin>
    <groupId>org.cyclonedx</groupId>
    <artifactId>cyclonedx-maven-plugin</artifactId>
  </plugin>
  ```
  *(Version is managed by `spring-boot-starter-parent`.)*
- **Gradle (`build.gradle`):**
  ```groovy
  plugins {
    id 'org.cyclonedx.bom' version '3.6.0' // Spring Boot 4 requires 3.0.0+
  }
  ```
- **Frontend note:** If the repo bundles npm packages, generate a separate `-frontend.cdx.json` with `@cyclonedx/cyclonedx-npm` and attach both to the GitHub Release.
- **SLSA Build Level 3 Release Pipeline Rule:** All Spring Boot / Maven repositories must release through the central isolated reusable workflow `dashaun-cloud/.github/.github/workflows/slsa-maven-release.yml@v1`:
  - Public GitHub Releases attach only the CycloneDX SBOM (`.cdx.json`, plus `.buildpack.cdx.json` when building OCI images), any `vex/*.vex.json` files, the Sigstore build provenance bundle (`.provenance.intoto.jsonl`), and `SHA256SUMS`. Executable `.jar` files are never published to public GitHub Releases.
  - Executable `.jar` artifacts are published privately to tetsube Nexus (`maven-releases`) over Tailscale (`tailscale/github-action`, `tag:ci`).
  - Build, attestation, publishing, and verification run in separate jobs with pinned action SHAs and no shared mutable Maven cache.
  - Every release uploads the CycloneDX SBOM to OWASP Dependency-Track (`https://dependencytrack.dashaun.cloud`).
  - Consumers verify downloaded JARs against `--signer-workflow dashaun-cloud/.github/.github/workflows/slsa-maven-release.yml --deny-self-hosted-runners`.

---

## 3. Observability & Actuator Contract
Every deployed app must be self-reporting:
- Expose `health`, `info`, `metrics`, `sbom`, and `modulith` (if applicable) Actuator endpoints safely.
- Populate build metadata (`git.properties` / `build-info.properties`) so `/actuator/info` reports the exact Spring Boot version, JVM version, and commit SHA.
- Configure OpenTelemetry/Micrometer exports to the shared Grafana LGTM stack.
- Never log secrets, API keys, tokens, or unredacted PII.

---

## 4. Chronicle Event Reporting (Communicating With `dashaun-cloud-core`)
Any meaningful change—upgrade, security scan/patch, restage, feature launch, or chaos experiment—must emit an **immutable Chronicle Event** to `dashaun-cloud-core`:

- **Endpoint:** `POST ${CHRONICLE_API_URL}/api/v1/events`
- **Auth Header:** `X-Chronicle-Key: ${CHRONICLE_API_KEY}`
- **Idempotency:** Always generate a unique `id` (ULID or UUID). Retries with the same `id` are safely ignored (`200 OK`).
- **Fixed Envelope:**
  ```json
  {
    "id": "evt_01J...",
    "timestamp": "2026-12-18T18:00:00Z",
    "domain": "dashaun.group",
    "repo": "dashaun-cloud/dashaun-cloud-core",
    "category": "UPGRADE",
    "summary": "Upgraded Spring Boot 4.1.3 to 4.2.0",
    "visibility": "PUBLIC",
    "source": "advisor-loop",
    "details": {}
  }
  ```
- **Allowed `category` values & `details` payloads:**
  - `UPGRADE`: `component` (`spring-boot` | `jvm` | `buildpack` | `stemcell` | `dependency`), `artifact`, `fromVersion`, `toVersion`, `track` (`GA` | `MILESTONE` | `RC` | `EA`), `prUrl`
  - `SECURITY`: `cveId`, `severity`, `status` (`DETECTED` | `PR_OPENED` | `PATCHED` | `AVOIDED`), `publishedAt`, `resolvedAt`, `affectedArtifact`, `runningVersion`, `sbomRef`
  - `RESTAGE`: `foundation`, `trigger` (`BUILDPACK_UPDATE` | `STEMCELL_UPDATE` | `JDK_PATCH`), `oldBuildpack`, `newBuildpack`, `downtimeMs`
  - `FEATURE`: `springProject`, `module`, `feature`, `agent`, `prUrl`
  - `CHAOS`: `experiment`, `targetFoundation`, `durationSeconds`, `requestsDropped`, `p99LatencyMs`
  - `LAUNCH`: `event`, `foundation`, `initialBootVersion`, `initialJvmVersion`, `liveUrl`
  - `RELEASE`: `version`, `tag`, `prerelease`, `releaseUrl`, `sbomUrl`
- **Visibility Guardrail:** Default to `PUBLIC` for normal releases, GA upgrades, and public CVEs. Use `GITHUB_AUTH` for deep failure logs, raw SBOM diffs, or canary/pre-GA regressions. **Never** emit embargoed or pre-disclosure security details to `PUBLIC`.

---

## 5. Automated Maintenance & Agent Behavior
- **Deterministic first:** Prefer OpenRewrite / Spring Application Advisor recipes for version migrations over free-form LLM edits.
- **Verify before claiming done:** Before opening or approving a PR, run:
  1. Unit tests and Spring Modulith `ModularityTests`
  2. Integration tests (using Testcontainers PostgreSQL where persistence is used)
  3. Build packaging with CycloneDX SBOM generation confirmed
- **Small, focused PRs:** One upgrade, one feature module, or one fix per PR. Include a crisp summary describing *what changed*, *why*, and *how it was verified*.
- **Graceful failure:** If a Milestone/RC or EA JVM upgrade breaks a recipe or test, do **not** suppress tests or bypass boundary checks. Capture the failing stack trace, mark visibility as `GITHUB_AUTH` if it reveals an unreleased regression, and open a draft PR / issue for human review.
- **One release tagger:** Only Advisor Promote, the release job of Advisor Cloud (`dashaun-cloud/advisor-cloud`), creates release tags for application repositories. It verifies each new `main` commit with a temporary CF deployment and then pushes the next patch tag. Agents and people merge to `main` and never push `v*` tags. To re-run a release or deploy for an existing tag, use the `workflow_dispatch` input of `release.yml` or `deploy.yml`. The `v1.x` tags of this `.github` repository version the reusable workflows and are cut by whoever changes them.

---

## 6. Cloud Foundry Deployment Standards (`manifest.yml`)
- Include `manifest.yml` at the repo root.
- `github.com/<org>/<repo>` deploys to the CF org with the same name, space `prod` (`cf target -o <org> -s prod`). `cf-deploy-verified.yml` uses that by default since `v1.5`.
- Enable zero-downtime rolling deployments and Actuator-backed HTTP health checks (`health-check-type: http`, `health-check-http-endpoint: /actuator/health/readiness`).
- Never hardcode credentials, routes for private spaces, or API keys—bind services via Cloud Foundry service instances or environment variables.
- Keep apps stateless where possible; externalize state to bound PostgreSQL/Redis services.
- Deploy only through the central reusable workflow `dashaun-cloud/.github/.github/workflows/cf-deploy-verified.yml`, called from the repo's `deploy.yml` when its `release` workflow completes. It verifies the JAR's provenance and SBOM, gates on Dependency-Track, does a rolling push, rolls back on a failed health check, and emits a Chronicle `LAUNCH` event. Agents run it end to end with no human approval gate; never `cf push` a release by hand.
- Apps that run under Docker Compose on a tailnet host instead of CF deploy the same way through `compose-deploy-verified.yml`, which verifies the release image digest and runs the host's forced-command `compose-deploy` script (pull by digest, replace one service, health check, roll back). Never `docker compose up` a release by hand.

---

## 7. Security & Repo Hygiene
- Do not commit secrets, `.env` files, or private certificates.
- Keep `README.md` current with the app's **domain**, **role in the fleet**, **required env vars**, and **how to run locally**.
- Document any new `@ApplicationModule` or public domain event when adding modules to a Modulith.

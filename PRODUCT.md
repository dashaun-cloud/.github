# PRODUCT.md — `dashaun.cloud` Software Factory & Spring Production Lab

## 1. Vision & Core Thesis
**A real software factory doesn't just stamp out new apps — it continuously measures, repairs, and proves how fast you close risk across the entire stack.**

`dashaun.cloud` is a live, self-reporting, multi-foundation **Spring Boot & Cloud Foundry Software Factory, Canary Lab, and Chaos Playground**. It connects automated Day-2 maintenance, early-access Spring/JVM lookahead testing, real inter-app traffic, and immutable SDLC storytelling into one public narrative — backed by real production telemetry rather than toy demos.

---

## 2. Core Value Propositions
1. **Time-to-Safe Over Snapshot CVE Counts:** Measures real operational velocity — **CVE Publish → Patch Time (MTTR)**, **Open CVE Age**, **Stemcell / VM Age**, **Buildpack / JVM Version Drift**, and **Spring Boot Currency** — rather than static "0 CVEs today" slides.
2. **"Zero-Exposure" (CVEs Avoided):** Because of early access to Spring releases, milestones, release candidates, and EA (next) JVMs, historical SBOM tracking proves how many CVEs the fleet was *never* affected by.
3. **Ecosystem Canary & OpenRewrite Authority:** Running representative apps covering Spring project artifacts across GA + LTS JVMs *and* Milestone/RC + EA JVMs catches regressions early and turns real-world migration failures into documented OpenRewrite recipes and upstream improvements.
4. **Live, Self-Stressing Resilience Lab:** Apps across multiple domains actively call each other with randomized bursts and Spring Batch jobs, ensuring rolling `cf push`, `cf restage`, graceful shutdowns, and multi-foundation chaos failovers are tested under real load.
5. **Spring AI Agent Showcase:** New Spring project features trigger an agent workflow that drafts, verifies, pauses for human approval, deploys a real example feature into a live app, and records the story in the timeline.

---

## 3. Domain Mapping
| Domain | Role in the Software Factory |
| :--- | :--- |
| **`dashaun.cloud`** | **Central Factory Chronicle & Architecture Hub.** Master timeline rolling up events across all domains, the Grafana observability stack at `grafana.dashaun.cloud`, and documentation. |
| **`dashaun.dev`** | **Workloads & App Routes (`*.dashaun.dev`).** Hosts the live Spring Boot matrix (GA vs. Milestone/RC, LTS vs. EA JVM, inter-app traffic generators). |
| **`dashaun.ai`** | **Spring AI Agent & Inference Layer (`*.dashaun.ai`).** Houses `agentrouter.dashaun.ai`, agent endpoints, and gated telemetry views. |
| **`dashaun.group`** | **First Live Showcase Domain (Timeline #1).** Backed by `github.com/dashaun-group`; demonstrates per-domain upgrade history, SBOMs, and CVEs avoided. |
| **`dashaun.cc`** | **Conference-Talk Sandbox (Timeline #2).** Used to launch new apps live on stage so `APP_LAUNCH` events hit the central timeline in real time. |
| **`dashaun.com`** | **Narrative Front Door.** Articles, talks, and the human story linking into `dashaun.cloud` for live proof. |

---

## 4. Architecture: Modulith-First Backend (`dashaun-cloud-core`)
Rather than burning infrastructure on dozens of duplicate JVMs, the backend uses a **Spring Modulith** (`2.2.x` on **Spring Boot 4.2.x**, **Java 25**) for maximum artifact coverage per GB of RAM on Cloud Foundry, paired with a thin distributed shell across multiple failure domains (`K11 / FD1` and `NUC / FD2`) for real traffic and chaos engineering.

### Core Modules in `dashaun-cloud-core` (`cloud.dashaun.core`)
* **`chronicle`** *(Phase 1 — Implemented First):* Immutable hierarchical event timeline, per-domain rollups, central feed API, and security metric rollups. Publishes `ChronicleEventIngested` internally.
* **`security`:** SBOM ingestion, **OWASP Dependency-Track** sync, historical CVE exposure, and "CVEs Avoided" calculations.
* **`agents`:** **Spring AI Agent** orchestration (`GraphAgent` / `CheckpointFeature` / A2A) connecting the factory's specialized agents.
* **`chaos`:** Multi-foundation fault injection, latency spikes, traffic bursts, and failover experiment orchestration.
* **`identity`:** **Spring Security GitHub OAuth2** gating separating public headline metrics from "Inside the Lab" deeper data.

---

## 5. The 5 Factory Agents (Built on Existing Assets)
Deterministic tools do the heavy lifting; focused agents routed through `agentrouter.dashaun.ai` orchestrate and narrate:

1. **Scout Agent** *(Release & CVE Watcher)* — Watches Spring project releases (Boot, Modulith, AI, Data, Batch), milestones/RCs, and newly published CVEs (`recent-cve-news`). Emits triggers.
2. **Maintenance Agent** *(Currency & Remediation)* — Wraps **Spring Application Advisor / OpenRewrite** (`advisor-loop`, `saa-concourse-pipelines-demo`) to open upgrade PRs and log Milestone/RC or EA JVM edge cases.
3. **Verifier Agent** *(CF Smoke & Guardrails)* — Runs SonarQube/ArchUnit/Modulith checks, pushes to a throwaway Cloud Foundry space, verifies Actuator health/smoke tests (`advisor-verify`), and reports back.
4. **Chronicle Agent** *(SBOM & Timeline Narrator)* — Collects build, PR merge, `cf push`, `cf restage`, and Dependency-Track events (`advisor-loop-dependencytrack`), computes Time-to-Safe metrics, and writes timeline events.
5. **Feature Builder Agent** *(Spring AI Showcase)* — Uses `AGENTS.md` context (`spring-ai-agents-md`) to draft a small real module/feature PR in a target Modulith, pauses at a `CheckpointFeature` for human approval, deploys, and logs the feature event.

---

## 6. Central Chronicle Event Schema
Every repo and agent emits an immutable event to `POST ${CHRONICLE_API_URL}/api/v1/events` (authenticated via `X-Chronicle-Key`, idempotent on `id`):

* **Fixed Envelope (indexed columns in PostgreSQL):**
  * `id` (ULID/UUID), `timestamp` (ISO-8601 UTC), `domain`, `repo`, `category`, `summary`, `visibility` (`PUBLIC` | `GITHUB_AUTH`), `source`
* **Typed `details` (`JSONB` column, polymorphic Java `sealed interface` discriminated by `category`):**
  * `UPGRADE`: `component` (`spring-boot` | `jvm` | `buildpack` | `stemcell` | `dependency`), `artifact`, `fromVersion`, `toVersion`, `track` (`GA` | `MILESTONE` | `RC` | `EA`), `prUrl`
  * `SECURITY`: `cveId`, `severity`, `status` (`DETECTED` | `PR_OPENED` | `PATCHED` | `AVOIDED`), `publishedAt`, `resolvedAt`, `affectedArtifact`, `runningVersion`, `sbomRef`
  * `RESTAGE`: `foundation`, `trigger` (`BUILDPACK_UPDATE` | `STEMCELL_UPDATE` | `JDK_PATCH`), `oldBuildpack`, `newBuildpack`, `downtimeMs`
  * `FEATURE`: `springProject`, `module`, `feature`, `agent`, `prUrl`
  * `CHAOS`: `experiment`, `targetFoundation`, `durationSeconds`, `requestsDropped`, `p99LatencyMs`
  * `LAUNCH`: `event`, `foundation`, `initialBootVersion`, `initialJvmVersion`, `liveUrl`

---

## 7. SBOM & Security Tracking Strategy
* **Per-Release Generation:** Every repo runs the CycloneDX plugin (`cyclonedx-maven-plugin` or Gradle `org.cyclonedx.bom` 3.x) inside CI, embedding `META-INF/sbom/application.cdx.json` inside the JAR (enabling Actuator SBOM) and attaching `.cdx.json` to each GitHub Release.
* **Central System of Record:** One central **OWASP Dependency-Track** instance backed by PostgreSQL ingests SBOMs across all orgs for portfolio-wide impact analysis, VEX, and historical CVE trends. (No duplicate `sbom-history` repo in every GitHub org.)
* **Storytelling Layer:** `dashaun-cloud-core` stores summarized vulnerability snapshots and timeline events for fast UI queries and "CVEs Avoided" diffs.

---

## 8. Public vs. GitHub-Gated Portal ("Inside the Lab")
* **Public (No Login):** Live Factory Pulse (total repos, apps up, open CVEs, CVEs avoided), Active Pipeline Ticker, Chaos Status Board, per-domain & central public timeline summaries.
* **GitHub OAuth2 (`GITHUB_AUTH`):** Historical time-series & raw SBOM diffs, OpenRewrite failure catalog (recipes that broke on Milestones/RCs + workarounds), exportable blueprints/workflows, and future read-only repo drift comparison.
* **Safety Rule:** Keep embargoed or pre-disclosure security details strictly off `PUBLIC`.

---

## 9. Phased Rollout Plan
1. **Phase 1 — Foundation & First Proof Point:**
   * Ship `dashaun-cloud-core` (`chronicle` module + PostgreSQL Flyway schema + `ModularityTests` + CF `manifest.yml`).
   * Add `AGENTS.md` standard across `dashaun-cloud` repos.
   * Wire `advisor-loop`, `advisor-verify`, and `advisor-loop-dependencytrack` to emit Chronicle events.
   * Attach CycloneDX SBOMs to `github.com/dashaun-group` releases and backfill its timeline.
2. **Phase 2 — Artifact Matrix & Inter-App Traffic:**
   * Deploy a 3-app starter mesh across 2 Cloud Foundry foundations (`GA + LTS JVM` vs. `RC + EA JVM` + traffic driver/batch job).
   * Launch `dashaun.cc` live into the central timeline.
3. **Phase 3 — Scale & Community Portal:**
   * Scale representative repos (100–200 generated variations across Spring starters/tracks).
   * Turn on `identity` (GitHub OAuth2) for gated OpenRewrite failure catalogs, raw SBOM diffs, and Feature Builder Agent PR workflows.

---

## 10. Existing Assets Being Reused
* **Automation:** `advisor-loop`, `advisor-verify`, `advisor-loop-dependencytrack`, `saa-concourse-pipelines-demo`
* **AI & Context:** `agentrouter.dashaun.ai`, `spring-ai-agents-md`
* **Observability & Quality:** Grafana LGTM + OTLP stack, private SonarQube CE, `cf-telemetry-viz`
* **Narrative Hooks:** `recent-cve-news`, `dashaun.com`, `dashaun.cloud`, `github.com/dashaun-group`

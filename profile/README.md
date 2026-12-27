<p align="center">
  <a href="https://dashaun.cloud" title="dashaun.cloud: connected homelab architecture">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/dashaun-cloud/.github/main/profile/banner-dark.svg">
      <img src="https://raw.githubusercontent.com/dashaun-cloud/.github/main/profile/banner-light.svg" alt="dashaun.cloud banner: DaShaun Carter's homelab running Cloud Foundry, local AI inference, and Grafana observability, from the application down to the firmware" width="100%">
    </picture>
  </a>
</p>

<p align="center">
  <a href="https://dashaun.cloud"><img alt="Website: dashaun.cloud" src="https://img.shields.io/badge/website-dashaun.cloud-1D4ED8"></a>
  <img alt="Cloud Foundry on KIND" src="https://img.shields.io/badge/Cloud%20Foundry-cf--for--k8s%20on%20KIND-15803D?logo=cloudfoundry&logoColor=white">
  <img alt="Local AI with Basalt, vLLM, and Ollama" src="https://img.shields.io/badge/local%20AI-Basalt%20%2B%20vLLM%20%2B%20Ollama-C2410C">
  <img alt="Observability with Grafana LGTM" src="https://img.shields.io/badge/observability-Grafana%20LGTM-6D28D9?logo=grafana&logoColor=white">
  <img alt="Failure domains under construction" src="https://img.shields.io/badge/failure%20domains-under%20construction-A16207">
  <a href="https://dashaun.com"><img alt="dashaun.com: talks and writing" src="https://img.shields.io/badge/dashaun.com-talks%20%26%20writing-121720"></a>
</p>

# dashaun.cloud: a real homelab for Spring, Cloud Foundry, and local AI

**dashaun-cloud** holds the automation behind [dashaun.cloud](https://dashaun.cloud), the homelab that [DaShaun Carter](https://dashaun.com), a Spring Developer Advocate, runs to practice building, running, and managing software end to end. It runs Cloud Foundry (cf-for-k8s) on a KIND Kubernetes cluster, serves local LLMs through AgentGateway on NVIDIA, AMD, and Apple Silicon hardware, keeps metrics, logs, traces, and profiles in Grafana LGTM, gates code quality with SonarQube, and is growing two failure domains for active-active Cloud Foundry and GemFire.

I run this lab so my conversations about platform engineering come from hands-on practice, from the frontend application all the way down to the firmware. The [interactive topology](https://dashaun.cloud) lets you click into every component and follow a request through it.

## How the lab is wired

<p align="center">
  <a href="https://dashaun.cloud" title="Open the interactive topology on dashaun.cloud">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/dashaun-cloud/.github/main/profile/topology-dark.svg">
      <img src="https://raw.githubusercontent.com/dashaun-cloud/.github/main/profile/topology-light.svg" alt="dashaun.cloud topology: Cloudflare Tunnel to Istio Gateway API and Cloud Foundry on KIND; Cloud Foundry uses service brokers, Grafana LGTM, and AgentGateway; AgentGateway reaches vLLM and Ollama MLX pools over a Tailscale mesh; K11 and NUC failure domains are under construction" width="100%">
    </picture>
  </a>
</p>

Public traffic arrives through an outbound-only Cloudflare Tunnel, so the home network has no inbound ports open. The Istio Gateway API routes it to Cloud Foundry, where Spring applications bind to brokered PostgreSQL, Redis, RabbitMQ, S3-compatible storage, and Vault. Applications call local models through AgentGateway, which validates an OIDC token and reaches the inference servers over an encrypted Tailscale mesh. Every layer reports OpenTelemetry data to Grafana.

## Environments

| Environment | Status | What runs there |
| --- | --- | --- |
| [Automation Environment](https://dashaun.cloud/environments/automation.html) | Live | Bare-metal Linux host with Docker, a multi-node KIND cluster with Cilium, Istio Gateway API, Cloud Foundry (cf-for-k8s), AgentGateway, Grafana LGTM, SonarQube CE, and a local OCI registry with a Nexus cache |
| [AI Infrastructure](https://dashaun.cloud/environments/ai-infrastructure.html) | Live | NVIDIA DGX Spark, RTX 5090, RTX 4090, AMD Ryzen AI Max+ PRO, and Apple Silicon behind one OpenAI-compatible endpoint, `agentgateway.dashaun.cloud/v1` |
| [K11 Environment (Failure Domain 1)](https://dashaun.cloud/environments/k11.html) | Under construction | GMKtec NucBox K11 cluster with 2.5 GbE switching and its own NAS |
| [NUC Environment (Failure Domain 2)](https://dashaun.cloud/environments/nuc.html) | Under construction | Intel NUC cluster running ESXi 8 with its own NAS |

## Local AI inference

| Accelerator | Runtime | Role |
| --- | --- | --- |
| NVIDIA DGX Spark | Basalt + Tensor Parallel | One 2-node pair for 1M-context reasoning, plus two standalone nodes serving 512K-context multimodal models |
| NVIDIA GeForce RTX 5090 | Basalt | Low-latency Mixture-of-Experts inference (35B-A3B) for coding, reasoning, and live demos |
| AMD Ryzen AI Max+ PRO (Radeon 8065S) | vLLM on ROCm | High-capacity mixture-of-experts models |
| Apple Silicon (M-Series) | Ollama with MLX | Quiet local inference for thinking, vision, tool calling, and embeddings |
| NVIDIA GeForce RTX 4090 Laptop | Basalt | Fast NVFP4-quantized inference (35B-A3B) with tool calling and reasoning |

The current model list is on the [AI Infrastructure page](https://dashaun.cloud/environments/ai-infrastructure.html) and in [models.json](https://dashaun.cloud/data/models.json).

## Software Factory

Advisor Loop proposes one Spring upgrade step at a time. Advisor Verify tests each change with a temporary Cloud Foundry deployment. Advisor Promote evaluates tested GitHub pull requests and creates the release tag for a verified default-branch commit. A reusable GitHub Actions workflow produces signed release evidence, and production workflows check provenance and Dependency-Track before deploying to Cloud Foundry or Docker Compose. Chronicle records deployment outcomes.

Read the [Software Factory walkthrough](https://dashaun.cloud/software-factory.html).

## Roadmap

- **Live today:** the Automation Environment and KIND cluster, multi-domain Cloud Foundry, AgentGateway with mixed AI hardware, durable Grafana LGTM, SonarQube CE with private SSO, and the Software Factory.
- **In progress:** vCenter and storage wiring for the NUC failure domain, ESXi 8 bring-up for the K11 failure domain, and wider verified deployment and pull request review coverage.
- **Next:** Cloud Foundry across both failure domains, an active-active GemFire data plane, and remediation proposals driven by Dependency-Track findings.
- **Later:** KEDA scale to zero, live reference implementations across the Spring portfolio, and automated chaos demos that evacuate a whole failure domain.

Follow along on the [project roadmap](https://dashaun.cloud/roadmap.html).

## Public repositories

| Repository | What it does |
| --- | --- |
| [dashaun-cloud.github.io](https://github.com/dashaun-cloud/dashaun-cloud.github.io) | The baked static site published to [dashaun.cloud](https://dashaun.cloud) by GitHub Actions |
| [.github](https://github.com/dashaun-cloud/.github) | Organization profile and reusable release and verified deploy workflows |
| [advisor-cloud](https://github.com/dashaun-cloud/advisor-cloud) | Advisor Loop, Verify, and Promote |
| [dashaun-cloud-core](https://github.com/dashaun-cloud/dashaun-cloud-core) | Chronicle, the fleet's live event record on Cloud Foundry |
| [llm-fleet-monitor](https://github.com/dashaun-cloud/llm-fleet-monitor) | Live Spring Boot + Compose HTML dashboard for the local LLM fleet at [llm-fleet-monitor.dashaun.cloud](https://llm-fleet-monitor.dashaun.cloud) |
| [sso-edge](https://github.com/dashaun-cloud/sso-edge) | Identity-aware edge for the private artifact repository, with a verified Compose deploy workflow |

## FAQ

### What is dashaun.cloud?

dashaun.cloud documents the homelab I run to practice building, running, and managing software end to end. It covers Cloud Foundry on KIND, local AI inference behind AgentGateway, Grafana LGTM observability, SonarQube quality gates, and two failure domains that are still under construction.

### Who runs it?

[DaShaun Carter](https://dashaun.com), a Spring Developer Advocate, author of *Pro Spring Boot 4*, and Testcontainers Champion. His talks, writing, and bio are at [dashaun.com](https://dashaun.com).

### How do applications reach the local AI models?

Every client calls one OpenAI-compatible endpoint, `https://agentgateway.dashaun.cloud/v1`, served by AgentGateway. The gateway validates an OIDC JWT, applies per-user CEL authorization, routes the request to Basalt, vLLM, tensor-parallel, or Ollama MLX backends over a private Tailscale mesh, and reports token usage to Grafana through OpenTelemetry.

### How is the lab reachable from the internet with no open ports?

Public traffic arrives through an outbound-only Cloudflare Tunnel, so the home firewall has no inbound ports open. Management tools, telemetry ingestion, and AI backends stay on an encrypted Tailscale mesh, and public apps sign in through OIDC SSO.

### Why build two failure domains?

The K11 cluster (Failure Domain 1) and the NUC cluster (Failure Domain 2) each get their own switching, compute, and NAS under one vCenter 8. That lets me show Cloud Foundry and active-active GemFire keep serving traffic while an entire failure domain is drained.

### Could I build something like this?

Yes. Most of the stack is open source you can run at home: KIND, Cloud Foundry (cf-for-k8s), AgentGateway, vLLM, Ollama, Grafana LGTM, and SonarQube CE. The [environment pages](https://dashaun.cloud) explain how each piece is wired.

## Machine-readable data

The site publishes its content as JSON for tools and AI agents: [topology.json](https://dashaun.cloud/data/topology.json), [models.json](https://dashaun.cloud/data/models.json), [roadmap.json](https://dashaun.cloud/data/roadmap.json), and [gallery.json](https://dashaun.cloud/data/gallery.json). A summary for language models lives at [dashaun.cloud/llms.txt](https://dashaun.cloud/llms.txt).

<sub>Last updated 2026-12-27. Explore the live lab at <a href="https://dashaun.cloud">dashaun.cloud</a>, see the <a href="https://dashaun.cloud/gallery.html">hardware gallery</a>, or read <a href="https://dashaun.cloud/about.html">why this lab exists</a>.</sub>

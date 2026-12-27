#!/usr/bin/env bash
# Builds the light and dark profile SVGs from the dashaun.cloud design tokens.
# IBM Plex Sans (OFL) and the brand avatar are embedded, because GitHub renders
# README images through a proxy that blocks external fonts and images.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SITE="${SITE:-$ROOT/../jbake-sources}"
OUT="$ROOT/profile"
UPDATED="${UPDATED:-$(jq -r .updated "$SITE/assets/data/topology.json")}"

FONT=$(base64 < "$SITE/assets/fonts/ibm-plex-sans-latin.woff2" | tr -d '\n')
AVATAR=$(base64 < "$SITE/assets/img/brand-avatar.png" | tr -d '\n')

theme() {
  if [ "$1" = light ]; then
    BG='#F4F1EA'; SURFACE='#FFFFFF'; SURFACE_ALT='#EBE6DC'; GRID='rgba(29,78,216,0.065)'; GRID_MAJOR='rgba(29,78,216,0.12)'
    INK='#121720'; MUTED='#4A5568'; SUBTLE='#5A6577'; BORDER='#D5CFC2'; BORDER_STRONG='#AFA796'
    AUTO='#1D4ED8'; CF='#15803D'; AI='#C2410C'; OBS='#6D28D9'; CON='#A16207'; EDGE='#0F766E'; MESH='#0369A1'
    AUTO_SOFT='rgba(29,78,216,0.06)'; AI_SOFT='rgba(194,65,12,0.06)'; CON_SOFT='rgba(161,98,7,0.07)'
  else
    BG='#0C1017'; SURFACE='#131A24'; SURFACE_ALT='#1A2331'; GRID='rgba(96,165,250,0.08)'; GRID_MAJOR='rgba(96,165,250,0.15)'
    INK='#ECF1F8'; MUTED='#A1B0C4'; SUBTLE='#7B8BA3'; BORDER='#253143'; BORDER_STRONG='#394B66'
    AUTO='#60A5FA'; CF='#4ADE80'; AI='#FB923C'; OBS='#A78BFA'; CON='#FBBF24'; EDGE='#2DD4BF'; MESH='#38BDF8'
    AUTO_SOFT='rgba(96,165,250,0.07)'; AI_SOFT='rgba(251,146,60,0.07)'; CON_SOFT='rgba(251,191,36,0.07)'
  fi
}

style() {
  cat <<EOF
  <style>
    @font-face { font-family: "Plex"; font-weight: 600 700; src: url("data:font/woff2;base64,${FONT}") format("woff2"); }
    .display { font-family: "Plex", "IBM Plex Sans", -apple-system, "Segoe UI", Helvetica, Arial, sans-serif; }
    .body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif; }
    .mono { font-family: SFMono-Regular, Consolas, "Liberation Mono", Menlo, monospace; }
    .flow { stroke-dasharray: 6 6; animation: flow 1.4s linear infinite; }
    @keyframes flow { to { stroke-dashoffset: -12; } }
    @media (prefers-reduced-motion: reduce) { .flow { animation: none; } }
  </style>
EOF
}

grid() {
  cat <<EOF
    <pattern id="minor" width="16" height="16" patternUnits="userSpaceOnUse"><path d="M16 0H0V16" fill="none" stroke="${GRID}" stroke-width="1"/></pattern>
    <pattern id="major" width="80" height="80" patternUnits="userSpaceOnUse"><rect width="80" height="80" fill="url(#minor)"/><path d="M80 0H0V80" fill="none" stroke="${GRID_MAJOR}" stroke-width="1"/></pattern>
EOF
}

crop_marks() { # width height
  local w=$1 h=$2
  cat <<EOF
  <g stroke="${AUTO}" stroke-width="1.5" opacity="0.55" fill="none">
    <path d="M14 34V14H34"/><path d="M$((w-34)) 14H$((w-14))V34"/>
    <path d="M14 $((h-34))V$((h-14))H34"/><path d="M$((w-34)) $((h-14))H$((w-14))V$((h-34))"/>
  </g>
EOF
}

chip() { # x label color width [dashed]
  local dash=""; [ "${5:-}" = dashed ] && dash=' stroke-dasharray="4 3"'
  cat <<EOF
    <g transform="translate($1 236)">
      <rect width="$4" height="32" rx="16" fill="${SURFACE}" stroke="$3" stroke-opacity="0.55"${dash}/>
      <circle cx="17" cy="16" r="5" fill="$3"/>
      <text x="29" y="21" class="display" font-size="14" font-weight="600" fill="${INK}">$2</text>
    </g>
EOF
}

banner() {
  theme "$1"
  cat <<EOF
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1280" height="320" viewBox="0 0 1280 320" role="img" aria-labelledby="t d">
  <title id="t">dashaun.cloud: connected homelab architecture</title>
  <desc id="d">Banner for the dashaun-cloud GitHub organization. DaShaun Carter's homelab runs Cloud Foundry on KIND, local AI inference behind AgentGateway, Grafana LGTM observability, and two failure domains under construction.</desc>
$(style)
  <defs>
$(grid)
    <clipPath id="avatar"><circle cx="150" cy="160" r="72"/></clipPath>
    <marker id="arrow" viewBox="0 0 8 8" refX="7" refY="4" markerWidth="7" markerHeight="7" orient="auto"><path d="M0 0L8 4L0 8z" fill="${AUTO}"/></marker>
  </defs>
  <rect width="1280" height="320" fill="${BG}"/>
  <rect width="1280" height="320" fill="url(#major)"/>
$(crop_marks 1280 320)

  <circle cx="150" cy="160" r="88" fill="none" stroke="${AUTO}" stroke-opacity="0.45" stroke-dasharray="3 5"/>
  <path d="M150 52V68M150 252V268M42 160H58M242 160H258" stroke="${AUTO}" stroke-opacity="0.55" stroke-width="1.5"/>
  <image x="78" y="88" width="144" height="144" clip-path="url(#avatar)" xlink:href="data:image/png;base64,${AVATAR}" href="data:image/png;base64,${AVATAR}"/>
  <circle cx="150" cy="160" r="72" fill="none" stroke="${BORDER_STRONG}" stroke-width="2"/>

  <text x="276" y="100" class="mono" font-size="13" letter-spacing="2.6" fill="${AUTO}">HOMELAB ARCHITECTURE  /  RUN FOR REAL</text>
  <text x="272" y="170" class="display" font-size="66" font-weight="700" letter-spacing="-1.5" fill="${INK}">dashaun.cloud</text>
  <text x="276" y="210" class="body" font-size="21" fill="${MUTED}">Cloud Foundry, local AI, and observability, from the app down to the firmware.</text>

$(chip 276 "Automation" "$AUTO" 112)
$(chip 398 "Cloud Foundry" "$CF" 136)
$(chip 544 "AI Infrastructure" "$AI" 166)
$(chip 720 "Observability" "$OBS" 132)
$(chip 862 "Under construction" "$CON" 172 dashed)

  <g fill="none" stroke-width="1.6">
    <path class="flow" d="M1106 64H1156" stroke="${AUTO}" marker-end="url(#arrow)"/>
    <path class="flow" d="M1186 80V122" stroke="${AUTO}" marker-end="url(#arrow)"/>
    <path class="flow" d="M1166 140H1116" stroke="${AUTO}" marker-end="url(#arrow)"/>
    <path class="flow" d="M1090 80V122" stroke="${AUTO}" marker-end="url(#arrow)" opacity="0.5"/>
    <path d="M1206 140H1226" stroke="${CON}" stroke-dasharray="3 4"/>
  </g>
  <rect x="1074" y="48" width="32" height="32" rx="7" fill="${SURFACE}" stroke="${EDGE}" stroke-width="2"/>
  <rect x="1166" y="48" width="40" height="32" rx="7" fill="${SURFACE}" stroke="${MESH}" stroke-width="2"/>
  <rect x="1166" y="124" width="40" height="32" rx="7" fill="${SURFACE}" stroke="${CF}" stroke-width="2"/>
  <rect x="1066" y="124" width="48" height="32" rx="7" fill="${SURFACE}" stroke="${AI}" stroke-width="2"/>
  <rect x="1228" y="124" width="24" height="32" rx="6" fill="none" stroke="${CON}" stroke-width="2" stroke-dasharray="4 3"/>
  <rect x="1104" y="180" width="64" height="24" rx="6" fill="${SURFACE}" stroke="${OBS}" stroke-width="2"/>
  <path class="flow" d="M1136 158V178" stroke="${OBS}" stroke-width="1.6" fill="none"/>

  <text x="1252" y="298" text-anchor="end" class="mono" font-size="12" letter-spacing="1.2" fill="${SUBTLE}">REV ${UPDATED}  /  github.com/dashaun-cloud</text>
</svg>
EOF
}

node() { # x y w h color title sub [dashed]
  local dash=""; [ "${8:-}" = dashed ] && dash=' stroke-dasharray="5 4"'
  cat <<EOF
  <g transform="translate($1 $2)">
    <rect width="$3" height="$4" rx="9" fill="${SURFACE}" stroke="$5" stroke-width="1.6"${dash}/>
    <rect x="0" y="10" width="4" height="$(( $4 - 20 ))" rx="2" fill="$5"/>
    <text x="16" y="25" class="display" font-size="15" font-weight="600" fill="${INK}">$6</text>
    <text x="16" y="45" class="mono" font-size="11" fill="${MUTED}">$7</text>
  </g>
EOF
}

label() { # x y text color [anchor]
  echo "  <text x=\"$1\" y=\"$2\" class=\"mono\" font-size=\"10.5\" fill=\"$4\" text-anchor=\"${5:-start}\">$3</text>"
}

diagram() {
  theme "$1"
  cat <<EOF
<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="720" viewBox="0 0 1280 720" role="img" aria-labelledby="t d">
  <title id="t">dashaun.cloud connected topology</title>
  <desc id="d">Public traffic enters through a Cloudflare Tunnel to the Istio Gateway API and Cloud Foundry on KIND in the Automation Environment. Cloud Foundry apps use service brokers, report telemetry to Grafana LGTM, and call local models through AgentGateway, which reaches vLLM and Ollama MLX pools in AI Infrastructure over a Tailscale mesh. Two failure domains, K11 and NUC, are under construction.</desc>
$(style)
  <defs>
$(grid)
    <marker id="arrow" viewBox="0 0 8 8" refX="7" refY="4" markerWidth="7" markerHeight="7" orient="auto"><path d="M0 0L8 4L0 8z" fill="${SUBTLE}"/></marker>
  </defs>
  <rect width="1280" height="720" fill="${BG}"/>
  <rect width="1280" height="720" fill="url(#major)"/>
$(crop_marks 1280 720)

  <text x="40" y="56" class="mono" font-size="12" letter-spacing="2.4" fill="${AUTO}">CONNECTED TOPOLOGY</text>
  <text x="40" y="88" class="display" font-size="26" font-weight="700" fill="${INK}">How a request moves through the lab</text>

  <!-- boundaries -->
  <rect x="40" y="214" width="790" height="436" rx="14" fill="${AUTO_SOFT}" stroke="${AUTO}" stroke-opacity="0.6" stroke-width="1.5"/>
  <text x="60" y="634" class="mono" font-size="11.5" letter-spacing="1.8" fill="${AUTO}">AUTOMATION ENVIRONMENT  /  KIND + CILIUM  /  LIVE</text>
  <rect x="880" y="214" width="360" height="256" rx="14" fill="${AI_SOFT}" stroke="${AI}" stroke-opacity="0.6" stroke-width="1.5"/>
  <text x="900" y="454" class="mono" font-size="11.5" letter-spacing="1.8" fill="${AI}">AI INFRASTRUCTURE  /  LIVE</text>
  <rect x="880" y="500" width="360" height="150" rx="14" fill="${CON_SOFT}" stroke="${CON}" stroke-opacity="0.8" stroke-width="1.5" stroke-dasharray="6 5"/>
  <text x="900" y="526" class="mono" font-size="11.5" letter-spacing="1.8" fill="${CON}">FAILURE DOMAINS  /  UNDER CONSTRUCTION</text>

  <!-- links -->
  <g fill="none" stroke="${SUBTLE}" stroke-width="1.6">
    <path class="flow" d="M180 176V272" marker-end="url(#arrow)"/>
    <path class="flow" d="M320 176V250H450V272" marker-end="url(#arrow)"/>
    <path class="flow" d="M180 336V392" marker-end="url(#arrow)"/>
    <path class="flow" d="M180 456V532" marker-end="url(#arrow)"/>
    <path class="flow" d="M265 392V370H390V340" marker-end="url(#arrow)"/>
    <path class="flow" d="M290 428H332" marker-end="url(#arrow)"/>
    <path class="flow" d="M450 336V392" marker-end="url(#arrow)"/>
    <path class="flow" d="M340 568H315V448H296" marker-end="url(#arrow)"/>
    <path class="flow" d="M560 304H845V150H872" marker-end="url(#arrow)"/>
    <path class="flow" d="M977 176V272" marker-end="url(#arrow)"/>
    <path class="flow" d="M1147 176V272" marker-end="url(#arrow)"/>
    <path class="flow" d="M880 166H860V428H798" marker-end="url(#arrow)"/>
    <path d="M1050 590H1070" stroke="${CON}" stroke-dasharray="4 4"/>
  </g>
$(label 190 198 "HTTPS tunnel" "$SUBTLE")
$(label 330 200 "agentgateway.dashaun.cloud" "$SUBTLE")
$(label 172 372 "TLS to Gorouter" "$SUBTLE" end)
$(label 172 502 "OSB bindings + Vault" "$SUBTLE" end)
$(label 276 364 "OIDC + Spring AI" "$SUBTLE")
$(label 460 370 "OTLP + token metrics" "$SUBTLE")
$(label 600 296 "encrypted mesh egress" "$SUBTLE")
$(label 852 474 "private OIDC" "$SUBTLE" end)

  <!-- nodes -->
$(node 40 120 300 56 "$EDGE" "Cloudflare Edge &amp; Tunnel" "zero inbound ports, TLS at the edge")
$(node 880 120 360 56 "$MESH" "Tailscale Private Mesh" "WireGuard overlay for private traffic")
$(node 70 280 220 56 "$MESH" "Istio Gateway API" "HTTPRoute gating")
$(node 340 280 220 56 "$AI" "AgentGateway" "one OpenAI-compatible endpoint")
$(node 70 400 220 56 "$CF" "Cloud Foundry" "cf-for-k8s, UAA, Spring apps")
$(node 340 400 220 56 "$OBS" "Grafana LGTM" "Loki, Tempo, Mimir, Pyroscope")
$(node 600 400 196 56 "$AUTO" "SonarQube CE" "quality gates")
$(node 70 540 220 56 "$CF" "Service Brokers" "Postgres, Redis, RabbitMQ, S3")
$(node 340 540 220 56 "$AUTO" "Container &amp; Artifact Cache" "OCI registry + Nexus")
$(node 900 280 155 56 "$AI" "Basalt + vLLM Pool" "OpenAI /v1")
$(node 1075 280 145 56 "$AI" "Ollama + MLX" "Apple Silicon")
  <text x="900" y="378" class="mono" font-size="11" fill="${MUTED}">NVIDIA DGX Spark  /  RTX 5090</text>
  <text x="900" y="398" class="mono" font-size="11" fill="${MUTED}">RTX 4090  /  AMD Ryzen AI Max+ PRO</text>
  <text x="900" y="418" class="mono" font-size="11" fill="${MUTED}">Apple Silicon (M-Series)</text>
$(node 900 562 150 56 "$CON" "K11 (FD1)" "NucBox + NAS" dashed)
$(node 1070 562 150 56 "$CON" "NUC (FD2)" "ESXi 8 + NAS" dashed)
  <text x="1060" y="636" text-anchor="middle" class="mono" font-size="10.5" fill="${CON}">vCenter 8 + active-active GemFire (planned)</text>

  <text x="40" y="690" class="mono" font-size="11.5" fill="${SUBTLE}">Source: dashaun.cloud/data/topology.json  /  updated ${UPDATED}  /  explore it live at dashaun.cloud</text>
</svg>
EOF
}

banner light > "$OUT/banner-light.svg"
banner dark > "$OUT/banner-dark.svg"
diagram light > "$OUT/topology-light.svg"
diagram dark > "$OUT/topology-dark.svg"
ls -la "$OUT"/*.svg

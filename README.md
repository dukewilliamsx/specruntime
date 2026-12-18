# specruntime

**A `<100ms` single-binary stateful OpenAPI mock server and local API twin.**

`specruntime` turns any OpenAPI 3.0, OpenAPI 3.1, or Swagger 2.0 spec into a live, stateful REST server—a fast, zero-dependency Prism alternative with persistent CRUD state, strict contract validation, deterministic seeded data, and hot reload.

---

## Install

### macOS

```sh
# Homebrew
brew install dukewilliamsx/tap/specruntime

# npx (Node.js)
npx specruntime api.yaml

# Shell installer (SHA-256 verified)
curl -fsSL https://raw.githubusercontent.com/dukewilliamsx/specruntime/main/install.sh | sh
```

### Windows

```powershell
# Scoop
scoop bucket add dukewilliamsx https://github.com/dukewilliamsx/scoop-bucket
scoop install specruntime

# npx (Node.js)
npx specruntime api.yaml

# PowerShell installer (SHA-256 verified, no admin required)
irm https://raw.githubusercontent.com/dukewilliamsx/specruntime/main/install.ps1 | iex
```

> **Windows SmartScreen Note:** `specruntime.exe` is an unsigned proprietary binary, so Windows Defender SmartScreen may display an "Unknown publisher" prompt on first run. Both `install.ps1` and Scoop verify the binary's SHA-256 hash against `checksums.txt` from the GitHub Release before running it.

### Linux

```sh
# Shell installer (SHA-256 verified)
curl -fsSL https://raw.githubusercontent.com/dukewilliamsx/specruntime/main/install.sh | sh

# npx (Node.js)
npx specruntime api.yaml
```

Or download `specruntime_linux_amd64.tar.gz` / `specruntime_linux_arm64.tar.gz` directly from [GitHub Releases](https://github.com/dukewilliamsx/specruntime/releases), verify against `checksums.txt`, and extract `specruntime`.

### Docker (`ghcr.io/dukewilliamsx/specruntime`)

```sh
docker pull ghcr.io/dukewilliamsx/specruntime:latest

# Standard local run (strictly bound to loopback 127.0.0.1, not LAN-exposed)
docker run --rm -p 127.0.0.1:8080:8080 \
  -v "$PWD/api.yaml:/spec/api.yaml:ro" \
  ghcr.io/dukewilliamsx/specruntime /spec/api.yaml
```

---

## Quick Start

```sh
specruntime api.yaml
specruntime --watch --seed 42 --port 8080 api.yaml
```

Key flags (must appear **before** the spec path):
- `--host 127.0.0.1` (overrides `SPECRUNTIME_HOST`; Docker defaults `SPECRUNTIME_HOST=0.0.0.0`)
- `--port 8080`
- `--watch` (hot reload on spec edits without wiping in-memory state)
- `--seed <int>` (deterministic mock generation)
- `--state-policy auto-seed|empty|fail`
- `--persist state.json`
- `--auth-mode none|loose|strict`
- `--contract-strict=true|false`, `--completion=true|false`, `--strict-plus`

---

## Licensing & Zero-Trust Offline Docker

- **Free Evaluation:** Runs out of the box with no key in 15-minute sessions (restart anytime, or use `--persist` to keep state across restarts).
- **Unlimited License ($40 one-time):** [Purchase on Polar](https://buy.polar.sh/polar_cl_1KVUYHGbcBHBtm1ZMQWVdV612KONgLoQC5Tgk30rNGk)
- **Activate once, run 100% offline forever:**

```sh
specruntime activate <license-key>
```

### Zero-Trust `--network=none` Docker Examples

Activate once on your host machine, then run containers completely air-gapped with `--network=none` (zero outbound or bridge networking). Because Docker forbids `-p` port publishing under `--network=none`, connect your test runner or app container via `--network=container:<name>` (or use a Docker Compose `internal: true` network):

**Option A — Mount host license directory (macOS / Linux):**

```sh
docker run -d --name specruntime-mock --network=none \
  -v ~/.config/specruntime:/config/specruntime:ro \
  -v "$PWD/api.yaml:/spec/api.yaml:ro" \
  ghcr.io/dukewilliamsx/specruntime /spec/api.yaml

# Query or attach your test container on the shared loopback:
docker run --rm --network=container:specruntime-mock curlimages/curl -fsS http://127.0.0.1:8080/health
```

**Option A — Mount host license directory (Windows PowerShell):**

```powershell
docker run -d --name specruntime-mock --network=none `
  -v "${env:APPDATA}\specruntime:/config/specruntime:ro" `
  -v "${PWD}\api.yaml:/spec/api.yaml:ro" `
  ghcr.io/dukewilliamsx/specruntime /spec/api.yaml

docker run --rm --network=container:specruntime-mock curlimages/curl -fsS http://127.0.0.1:8080/health
```

**Option B — Portable `SPECRUNTIME_LICENSE` token (CI / Docker):**

```sh
docker run -d --name specruntime-mock --network=none \
  -e SPECRUNTIME_LICENSE="$(specruntime license --token)" \
  -v "$PWD/api.yaml:/spec/api.yaml:ro" \
  ghcr.io/dukewilliamsx/specruntime /spec/api.yaml

docker run --rm --network=container:specruntime-mock curlimages/curl -fsS http://127.0.0.1:8080/health
```

**Alternative (Docker Compose air-gapped internal network):**

```yaml
networks:
  airgap:
    driver: bridge
    internal: true
```

---

## Honest Scope & Boundaries

**What works cleanly today:**
- OpenAPI 3.0, OpenAPI 3.1, and Swagger 2.0 (normalized in memory to OpenAPI 3.0 for JSON bodies)
- Stateful CRUD collections, nested scoped resources (`/users/{userId}/posts`), and singletons
- Request validation (query, path, headers, JSON bodies, security schemes via `--auth-mode`)
- Wrapper pagination slicing (`limit`, `offset`, `page` on wrapped collection responses)
- `application/json`, RFC 6839 `+json` media types, `text/*`, `HEAD`, `OPTIONS`, and `x-gofakeit` directives
- Deterministic seeded generation, schema-level/media-type examples, and startup contract linting

**What is not built yet:**
- XML request/response serialization
- `application/x-www-form-urlencoded` or `multipart/form-data` request bodies
- Arbitrary query filtering and sorting (`?status=open&sort=-created_at`)
- Outbound webhooks / OpenAPI callbacks
- HTTP Record / Replay proxy mode

---

## License

All rights reserved — closed-source commercial binary. Free 15-minute evaluation sessions require no license key; unlimited runs require a [$40 one-time license via Polar](https://buy.polar.sh/polar_cl_1KVUYHGbcBHBtm1ZMQWVdV612KONgLoQC5Tgk30rNGk).
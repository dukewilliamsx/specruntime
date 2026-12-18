# specruntime

**A `<100ms` single-binary OpenAPI specification runtime. Executes OpenAPI 3.0, 3.1, and Swagger 2.0 contracts locally as live, stateful HTTP systems.**

---

## What a Spec Runtime Is

Normally, an OpenAPI specification is treated as passive paper—read by humans in docs pages, checked statically by linters, or fed into code generators that spit out boilerplate files you still have to implement.

A Spec Runtime treats the OpenAPI document directly as an executable program. Just as an SQL engine executes SQL declarations or a runtime VM executes bytecode, specruntime compiles an OpenAPI spec into a live, stateful HTTP process in memory (<100ms) and executes it faithfully according to the contract.

Here are the 5 pillars that actually make it a runtime rather than a responder:

**1. The Contract Is the Execution Graph (Not Static Routes):**
At boot, specruntime parses and validates the specification (OpenAPI 3.0, 3.1, or Swagger 2.0 normalized in memory), builds a specificity-ranked route table, infers resource topologies (collections, item instances, path-scoped sub-resources, singletons), and maps every contract-declared response, status code, parameter, and security requirement into an active execution engine. Edit the spec (--watch), and the runtime recompiles and swaps the new contract underneath live state without restarting.

**2. Stateful Resource Lifecycles (Memory & Persistence):**
Because REST specifications model resources rather than isolated URLs, the runtime maintains actual state (--state-policy auto-seed|empty|fail, --persist):
- POST creates and stores resource instances (completing server-supplied required fields or honoring verbatim input).
- GET retrieves stored instances and slices wrapped pagination collections consistently.
- PUT replaces state while preserving resource identity; PATCH merges partial updates; DELETE removes stored instances.

**3. Deterministic Value Evaluation Hierarchy (Provided-Sources Principle):**
A real runtime cannot resolve data arbitrarily—it follows a strict, deterministic precedence chain from highest authority to lowest:
request body → URL path parameters → stored state → explicit contract values (const, examples, x-gofakeit, default) → deterministic seeded synthesis.
With --seed and ordered key traversal, the exact same specification, seed, and sequence of requests executes identically every time.

**4. Strict Contract Honesty (Scream Policy):**
Compilers and runtimes do not quietly gloss over contradictions in source code—they surface them.
- At compile/boot time (lint): Exposes internal contradictions inside the spec itself (e.g., an example violating an enum, unreachable path parameters, conflicting extension directives) and declares cleanly what the runtime chose rather than silently emitting broken shapes.
- At runtime (validate, --auth-mode, --contract-strict, --strict-plus, StampField): Rejects non-conforming requests with contract-defined error schemas (400/401/405/406), prevents undeclared fields from leaking into sealed schemas (additionalProperties: false), and validates its own generated payloads against the schema (including OAS 3.1 JSON Schema 2020-12 rules) so the runtime never violates the contract it is executing.

**5. The Explicit Language Boundary (Why It Stops Where OpenAPI Stops):**
Every runtime executes what its specification language can express:
- An OpenAPI spec expresses interface shape, validation rules, security requirements, media types, HTTP status/error semantics, and CRUD resource lifecycles.
- It does not express domain business math (bank balances, tax rules, workflow approvals). specruntime states that boundary cleanly rather than inventing fake domain logic—everything the contract specifies runs live; everything outside the contract belongs to your domain code.

---

## Licensing, Privacy & Architecture Facts

- **Distribution:** Single closed-source static binary (`CGO_ENABLED=0`, `-trimpath`, zero external runtime dependencies).
- **Evaluation & Pricing:** Free **15-minute evaluation sessions** out of the box with the full feature set unlocked (no account or key required; graceful shutdown flushes `--persist`; restart anytime). Unlimited offline runs cost **$40 one-time** via **[Polar](https://buy.polar.sh/polar_cl_1KVUYHGbcBHBtm1ZMQWVdV612KONgLoQC5Tgk30rNGk)** (multi-device activation).
- **Zero Telemetry & Local-First:** Binds `127.0.0.1` by default, collects zero analytics, and makes zero outbound network calls during execution. `specruntime activate <key>` verifies once against `api.polar.sh` and stores a local receipt (`~/.config/specruntime/license.json` on macOS/Linux, `%AppData%\specruntime\license.json` on Windows); every run afterward executes 100% offline.

---

## Install

### macOS & Linux (Homebrew Formula)

```sh
brew install dukewilliamsx/tap/specruntime
```

*(Standard Homebrew Formula—no macOS Cask quarantine prompts.)*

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

> **Windows SmartScreen & Checksum Verification:** `specruntime.exe` is an unsigned proprietary binary, so Windows Defender SmartScreen may show an "Unknown publisher" prompt on browser downloads. Both Scoop and `install.ps1` verify the archive SHA-256 against `checksums.txt` before execution. VirusTotal scan verification links for each release binary are published on [GitHub Releases](https://github.com/dukewilliamsx/specruntime/releases).

### Linux / macOS Shell Installer & `npx`

```sh
# Shell installer (SHA-256 verified)
curl -fsSL https://raw.githubusercontent.com/dukewilliamsx/specruntime/main/install.sh | sh

# npx (zero postinstall scripts; OS binary resolved via optionalDependencies)
npx specruntime api.yaml
```

Direct `.tar.gz` / `.zip` archives and `checksums.txt` are available on [GitHub Releases](https://github.com/dukewilliamsx/specruntime/releases).

### Docker (`ghcr.io/dukewilliamsx/specruntime`)

```sh
docker pull ghcr.io/dukewilliamsx/specruntime:latest
```

Multi-arch (`linux/amd64`, `linux/arm64`) image built on `gcr.io/distroless/static-debian12` with `SPECRUNTIME_HOST=0.0.0.0` and `SPECRUNTIME_CONFIG_DIR=/config/specruntime`.

---

## CLI Commands, Flags & Environment Reference

### Commands

```sh
specruntime [flags] <spec-path>
specruntime activate [--export-token] <license-key>
specruntime license [--token]
specruntime version
```

*(All flags must appear **before** `<spec-path>`.)*

### Runtime Flags

| Flag | Type | Default | Behavior |
|---|---|---|---|
| `--host` | `string` | `"127.0.0.1"` | Host/interface to bind on (overrides `SPECRUNTIME_HOST`) |
| `--port` | `int` | `8080` | Port to listen on |
| `--watch` | `bool` | `false` | Enable watch mode for hot reload without dropping runtime state |
| `--seed` | `int` | `0` | Seed for deterministic generation (`0` = random) |
| `--state-policy` | `string` | `"auto-seed"` | Policy for empty state (`auto-seed`, `empty`, `fail`) |
| `--persist` | `string` | `""` | Path to JSON file for persistent state storage |
| `--auth-mode` | `string` | `"loose"` | Auth validation mode: `none` (skip), `loose` (check headers/query exist), `strict` (check format) |
| `--contract-strict` | `bool` | `true` | Enable strict contract validation (no fallbacks) |
| `--strict-plus` | `bool` | `false` | Reject request bodies sent to operations that declare none, and empty bodies where one is required |
| `--completion` | `bool` | `true` | Complete server-owned required fields on `POST` from the response schema; `--completion=false` for verbatim echo |
| `--max-array` | `int` | `1000` | Maximum array size safety ceiling for generator |

### Environment Variables

- `SPECRUNTIME_HOST` — Default bind host when `--host` is not explicitly passed.
- `SPECRUNTIME_CONFIG_DIR` — Override directory where `license.json` is stored and read.
- `SPECRUNTIME_LICENSE` — Portable offline license token printed by `specruntime license --token` (for containers and CI).

---

## Docker & Air-Gapped (`--network=none`) Usage

### Standard Loopback Run

```sh
docker run --rm -p 127.0.0.1:8080:8080 \
  -v "$PWD/api.yaml:/spec/api.yaml:ro" \
  ghcr.io/dukewilliamsx/specruntime /spec/api.yaml
```

### Air-Gapped (`--network=none`) Containers

Docker disables `-p` port publishing when `--network=none` is set. Run `specruntime` completely isolated from bridge and internet networking, and attach your client or test container via `--network=container:specruntime-run` (or use a Docker Compose `internal: true` network):

**Option A — Mount host license directory (macOS / Linux):**

```sh
docker run -d --name specruntime-run --network=none \
  -v ~/.config/specruntime:/config/specruntime:ro \
  -v "$PWD/api.yaml:/spec/api.yaml:ro" \
  ghcr.io/dukewilliamsx/specruntime /spec/api.yaml

docker run --rm --network=container:specruntime-run <your-client-image>
```

**Option A — Mount host license directory (Windows PowerShell):**

```powershell
docker run -d --name specruntime-run --network=none `
  -v "${env:APPDATA}\specruntime:/config/specruntime:ro" `
  -v "${PWD}\api.yaml:/spec/api.yaml:ro" `
  ghcr.io/dukewilliamsx/specruntime /spec/api.yaml

docker run --rm --network=container:specruntime-run <your-client-image>
```

**Option B — Portable `SPECRUNTIME_LICENSE` token (CI / `--network=none` Docker):**

```sh
docker run -d --name specruntime-run --network=none \
  -e SPECRUNTIME_LICENSE="$(specruntime license --token)" \
  -v "$PWD/api.yaml:/spec/api.yaml:ro" \
  ghcr.io/dukewilliamsx/specruntime /spec/api.yaml

docker run --rm --network=container:specruntime-run <your-client-image>
```

**Alternative (Docker Compose `internal: true` network):**

```yaml
networks:
  airgap:
    driver: bridge
    internal: true
```

---

## Current Scope & Explicit Boundaries (`v1.0.0`)

**Executed in `v1.0.0`:**
- OpenAPI 3.0, OpenAPI 3.1 (`const`, plural `examples`, numeric `exclusiveMinimum`/`exclusiveMaximum`, multi-type arrays), and Swagger 2.0 (normalized in memory to OpenAPI 3.0 for JSON contracts)
- Stateful CRUD collections, nested path-scoped sub-resources (`/users/{id}/posts`), and singletons
- Request validation (`query`, `path`, `header`, JSON bodies) and `401` credential enforcement (`Bearer`, `Basic`, header/query `ApiKey`)
- Wrapped collection pagination slicing (`limit`, `offset`, `page` on wrapped responses)
- `application/json`, `+json` media types (including `; charset=...` parameters), `text/*`, `HEAD`, `OPTIONS`, CORS, `x-gofakeit` directives, deterministic seeded synthesis, hot reload, and startup lint

**Not executed / out of scope in `v1.0.0`:**
- Domain business logic and custom application workflows
- `application/xml`, `application/x-www-form-urlencoded`, and `multipart/form-data` bodies (`415` / `406`)
- Arbitrary query filtering, sorting, and cursor pagination
- Shared state linking across flat vs. nested paths (`/users/{id}/orders` ↔ `/orders`), parent-existence `404` checks, and cascading `DELETE`s
- `403` OAuth scope, cookie `apiKey`, and OpenID/mutualTLS checks
- `202 Accepted` async job transitions, `Idempotency-Key` / `429` simulation, outbound webhooks/callbacks, and live upstream record/replay

---

## License & Copyright

All rights reserved — closed-source commercial software.
Free 15-minute evaluation sessions require no key; unlimited duration offline runs require a [$40 one-time license via Polar](https://buy.polar.sh/polar_cl_1KVUYHGbcBHBtm1ZMQWVdV612KONgLoQC5Tgk30rNGk).
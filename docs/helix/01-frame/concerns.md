---
ddx:
  id: helix.concerns
  depends_on: [helix.prd]
  review:
    self_hash: d22f8007944e442262ef2de1021079482f0c6ded29af8fed6f460cb6540055f3
    deps:
      helix.prd: 6703170c71275bba7d108c4f9c329d32e4104f9c965278db888ad43cdc3ca367
    reviewed_at: "2026-07-11T04:03:37Z"
---

# Project Concerns

Project Concerns declare active cross-cutting context for downstream work. They
are not principles, requirements, ADRs, test plans, or implementation tasks.

## Active Concerns

| Concern | Source | Areas | Why Active | Key Practices |
|---------|--------|-------|------------|---------------|
| rust-cargo | library (`<helix-plugin>/workflows/concerns/rust-cargo`) | `area:all` (server/core; everything except `area:ui` and `area:website`) | Axon is implemented in Rust as a Cargo workspace; every crate, test, and CI gate flows through the Rust toolchain. | Pinned toolchain (`rust-toolchain.toml`, 1.99.0); `[lints] workspace = true` in every crate; `#![forbid(unsafe_code)]` in most library crates (see overrides); `cargo fmt --all -- --check` and `cargo clippy --workspace --no-deps -- -D warnings -D clippy::todo -D clippy::unimplemented -D clippy::dbg_macro -D clippy::print_stdout -D clippy::unwrap_used` on every PR, with `cargo deny check advisories`; full `cargo deny check` and `cargo machete crates` in the heavy suite; workspace-level dependency declarations. |
| typescript-bun | library (`<helix-plugin>/workflows/concerns/typescript-bun`) | `area:ui` only | The admin web UI (`ui/`) is a SvelteKit + TypeScript app run with Bun; it is the single non-Rust implementation surface. | `cd ui && bun run audit && bun run typecheck && bun run lint && bun test src/ && bun run build` quality gate (CI runs it, plus `check:story-coverage`, when `ui/` changes); Bun as package manager and script runner (`bun.lock` committed); Biome with tabs, line width 100, `noUnusedImports` and `noExplicitAny` as errors; `tsconfig` with `strict`, `noUncheckedIndexedAccess`, `exactOptionalPropertyTypes`, `verbatimModuleSyntax`; Vite bundling via SvelteKit. |
| security-owasp | library (`<helix-plugin>/workflows/concerns/security-owasp`) | `area:all` (cross-cutting, both stacks) | Axon is an auditable transactional store for agentic apps; authn/authz, input validation, and audit integrity are core product properties, not add-ons. | Tailscale-delegated identity (ADR-005) with tenant/user JWT credentials layered on top (ADR-018); deny-by-default RBAC on all handlers; JSON Schema validation on entity write paths; parameterized SQL only; per-actor rate limiting; structured non-leaking errors; immutable audit log (axon-audit); rustls for TLS clients; no secrets in source control; `cargo deny check advisories` on every PR and full `cargo deny check` in the heavy suite; `bun run audit` when `ui/` changes; gitleaks secrets scan on every PR and push to `master` (`secrets.yml`). |
| hugo-hextra | library (`<helix-plugin>/workflows/concerns/hugo-hextra`) | `area:website` | The product microsite lives in `website/` and is built with Hugo + the Hextra theme. | `cd website && hugo --gc --minify` must build without errors; Hugo 0.159.2 extended pinned in CI (`pages.yml`, `fetch-depth: 0`, `HUGO_ENVIRONMENT=production`, deploys on push to `master`); Hextra v0.12.1 via Hugo Modules; base URL `https://DocumentDrivenDX.github.io/axon/`. |
| demo-asciinema | library (`<helix-plugin>/workflows/concerns/demo-asciinema`) | `area:website`, `area:cli` | CLI demo reels are recorded with asciinema and embedded in the microsite. | Demo sources in `docs/demos/quickstart/` (`demo.sh`, `Dockerfile`, `README.md`); cast output at `website/static/demos/quickstart.cast`; record via `docker build -t axon:recording docs/demos/quickstart/ && docker run --rm -v $(pwd)/website/static/demos:/recordings axon:recording`; terminal dimensions 100 cols × 35 rows. |
| e2e-playwright | library (`<helix-plugin>/workflows/concerns/e2e-playwright`) | `area:ui` | Fills the `e2e-framework` slot (shipped default); the admin UI's core flows are verified in a real browser. | Specs in `ui/tests/e2e/*.spec.ts`; `playwright.e2e*.config.ts` start a real `axon serve` through `webServer` (in-memory, SQLite, or PostgreSQL storage); `scripts/test-ui-e2e-docker.sh` runs the suite in Docker; the heavy suite runs `cd ui && bun run test:e2e:postgres`; traces on first retry. |

> **Plugin source**: concern packages resolve from the centrally installed
> HELIX plugin; `<helix-plugin>` above means that plugin's root, not a path in
> this repository (the vendored copy at `.ddx/plugins/helix/` was removed).
> Reconciled against helix 0.26.0 `practices.md` for each active concern on
> 2026-12-04: library practices apply except where Project Overrides records
> a deviation. Rows whose Authority reads **Gap** are library practices axon
> does not follow yet and has not decided to waive.

## Project Overrides

| Concern | Practice | Override | Authority |
|---------|----------|----------|-----------|
| rust-cargo | Rust edition | Currently 2021; upgrade to 2024 is tracked work | Tracked in issue tracker |
| rust-cargo | MSRV | 1.99.0, equal to the pinned toolchain | Cargo.toml (`rust-version`), rust-toolchain.toml |
| rust-cargo | Toolchain pinning via wrapper script | `rust-toolchain.toml` at project root — standard rustup mechanism, equivalent reproducibility | rust-toolchain.toml |
| rust-cargo | Unsafe code policy (library: `// SAFETY:` comment plus local `#[allow(unsafe_code)]` per block) | Workspace sets `unsafe_code = "warn"`. `#![forbid(unsafe_code)]` in axon-api, axon-audit, axon-config, axon-core, axon-esf, axon-graphql, axon-mcp, axon-registry, axon-render, axon-schema, axon-sim, axon-storage. Not forbidden: axon-cli, axon-control-plane, axon-cypher, axon-cypher-ast, axon-server; project code there must still not introduce `unsafe` blocks | Needs ADR |
| rust-cargo | Workspace lints | `[workspace.lints]` configured with clippy pedantic+nursery (resolved) | Cargo.toml |
| rust-cargo | cargo-deny | `deny.toml` configured for license, advisory, ban, source checks (resolved) | deny.toml |
| rust-cargo | Quality gates on every PR (library: fmt, clippy `--all-targets`, deny, machete, test) | PR CI runs fmt, `cargo deny check advisories`, clippy without `--all-targets`, and `cargo test --workspace` skipping PostgreSQL suites. Full `cargo deny check`, `cargo machete crates`, PostgreSQL conformance, and e2e run in the heavy suite: weekly, on release, and on PRs labelled `ci:full`; the evidence gate requires heavy-suite evidence for PRs that touch code | `.github/workflows/ci.yml`, `.github/workflows/heavy.yml` |
| rust-cargo | Crate layout (library: libraries in `crates/`, binaries in `tools/` or `bin/`) | Library and binary crates both live in `crates/`; build tooling lives in `xtask/` | Project convention |
| rust-cargo | Test layout (library: integration tests in `tests/integration/`) | Integration tests are per-crate files in `crates/<crate>/tests/*.rs` | Project convention |
| rust-cargo | Test tooling | proptest, criterion, testcontainers, and tempfile are adopted; loom, rstest, insta, and `cargo llvm-cov` are not | Project convention |
| rust-cargo | Configuration (library: one `Config` layered with `figment`; `std::env::var` banned outside the config module via clippy `disallowed-methods`) | `axon-config` loads TOML with `serde`/`toml`/`dirs`; no `figment`; no `clippy.toml`, so `std::env::var` is not banned and is read in other crates (e.g. axon-cli, axon-graphql) | **Gap** — no decision recorded |
| typescript-bun | Default scope (whole project) | Scoped to `area:ui` beads only; Rust crates remain governed by rust-cargo | ADR-001, ADR-006 |
| typescript-bun | Frontend framework (shipped default react-nextjs) | SvelteKit (Svelte 5, runes) with adapter-static; Vite bundler (SvelteKit default); located at `ui/` | ADR-006 |
| typescript-bun | Serving model | Dev: `cd ui && bun run dev` (Vite on :5173, proxies API to :3000). Build: `bun install && bun run build`. axum serves static files from `--ui-dir`; Phase 2 embeds assets in the binary | ADR-006 |
| typescript-bun | Server, config, and workspace practices (`Bun.serve()`, `zod` `env.ts`, Bun workspaces) | Not applicable — `ui/` is one package built to static assets; there is no Bun server process or runtime config module | ADR-006 |
| typescript-bun | No `package-lock.json` | Applies to `ui/`. The root `package.json`/`package-lock.json` hold the npm-managed `@redwoodjs/agent-ci` dev tool, and `sdk/typescript` is built with npm in CI | Project convention |
| security-owasp | Authentication | Tailscale whois via tsnet/LocalAPI; guest mode with synthetic actor identity when Tailscale is unavailable; tenant/user credentials (JWT) and provider federation layered on that identity; no password storage — no email+password provider exists yet | ADR-005, ADR-018 |
| security-owasp | TLS termination | Delegated to Tailscale (MagicDNS automatic certs) or a reverse proxy; axon listens on localhost by default | ADR-005 |
| security-owasp | CSP headers | Not applicable — API-first service; no user-supplied HTML rendered in a browser context | ADR-005 (rationale recorded here) |
| security-owasp | CSRF protection | Not applicable — bearer-style Tailscale identity, not cookies | ADR-005 (rationale recorded here) |
| security-owasp | CORS | Not expected in the primary Tailscale-mesh deployment; if the admin UI is served cross-origin, CORS is scoped to that origin only | ADR-005, ADR-006 |
| security-owasp | Password storage | Not applicable — authentication fully delegated to Tailscale | ADR-005 |
| security-owasp | Dependency audit on every PR | `cargo deny check advisories` runs in the PR Rust job, so docs-only PRs (which skip `ci.yml`) are not audited; `bun run audit` runs only when `ui/` changes. Advisories present when the gate was added are baselined with a reason and tracking bead: `deny.toml` `[advisories].ignore` (axon-f9a3b7d7, axon-3a7c2b1b) and `ui/scripts/audit.sh` (axon-f065393a, SvelteKit 3) | `.github/workflows/ci.yml`, `deny.toml`, `ui/scripts/audit.sh` |
| security-owasp | Secrets scanning (`gitleaks`/`trufflehog`) on PRs | gitleaks 8.30.1 scans the commits each PR or `master` push adds, with no paths-ignore. `.gitleaks.toml` allowlists the removed vendored HELIX paths and GraphQL idempotency keys in tests; `.gitleaksignore` pins the ddx tsnet state committed in e1428bae, which is treated as compromised (rotation: axon-5396a755) | `.github/workflows/secrets.yml`, `.gitleaks.toml`, `.gitleaksignore` |
| hugo-hextra | Scope | `area:website` — `website/` directory only | Project convention |
| hugo-hextra | Microsite Playwright tests in `website/e2e/` | None exist; the microsite gate is the Hugo build in `pages.yml` | **Gap** — no decision recorded |
| demo-asciinema | Scope | CLI demo reels for the microsite only | Project convention |
| demo-asciinema | Terminal dimensions (library: 100×30) | 100×35 | `docs/demos/quickstart/Dockerfile` |
| demo-asciinema | Recording flow (library: Claude credential mounts, GIF export, `.cast` copied from `docs/demos/<name>/recordings/`) | The quickstart demo calls no agent, so no credential mounts; the container writes the `.cast` straight to `website/static/demos/`; no GIF is produced | Project convention |
| demo-asciinema | `demo.sh` runs in CI | Not run in any workflow | **Gap** — no decision recorded |
| e2e-playwright | Test location (library: `<project-root>/e2e/`) | `ui/tests/e2e/` | Project convention |
| e2e-playwright | Video recording (`video: 'on'`) | Not enabled; configs use `trace: 'on-first-retry'` | **Gap** — no decision recorded |
| e2e-playwright | `aria-current="page"` assertion on the active nav item | No spec asserts it, and `ui/src` does not set `aria-current`, although `docs/helix/02-design/DESIGN.md` requires it | **Gap** — required gate in the library, not met |
| e2e-playwright | Screenshot baselines | None committed | **Gap** — no decision recorded |
| e2e-playwright | Runs on every PR | Runs in the heavy suite only (PostgreSQL storage) | `.github/workflows/heavy.yml` |

## Area Labels

This project uses the following area labels for concern scoping:

| Label | Applies to |
|-------|-----------|
| `area:all` | Every bead |
| `area:api` | HTTP/gRPC server layer (axon-api, axon-server) |
| `area:cli` | axon-cli |
| `area:data` | Storage adapters, schema validation (axon-storage, axon-schema) |
| `area:ui` | Admin web UI (SvelteKit, `ui/`) |
| `area:website` | Product microsite (Hugo + Hextra, `website/`) |

## Concern Conflicts

| Conflict | Resolution |
|----------|------------|
| rust-cargo vs. typescript-bun (both are language-runtime candidates) | Rust owns the server and core: all `crates/*` work, the API/gRPC layer, storage, CLI, and tooling are governed by rust-cargo. TypeScript/Bun is a scoped secondary, limited to `area:ui` — the SvelteKit admin UI under `ui/` and its SDK surface. A bead labeled `area:ui` follows typescript-bun practices; every other bead follows rust-cargo. Neither concern's practices leak across the boundary. |

## Slot Records

Exclusive-slot resolution per the HELIX plugin's `workflows/concerns/slots.yml`
(resolution order: operator override → shipped default → recorded assumption).
Operator overrides are recorded in `docs/helix/01-frame/concerns.local.yml`.

| Slot | Filler | Source | Shipped Default | Notes |
|------|--------|--------|-----------------|-------|
| language-runtime | rust-cargo | operator-override | typescript-bun | Deviation from shipped default. typescript-bun remains active as a **scoped secondary** for `area:ui` only (SvelteKit admin UI + SDK); it does not fill this slot. See Concern Conflicts. |
| frontend-framework | sveltekit | operator-override | react-nextjs | Recorded deviation from shipped default, governed by ADR-006 (SvelteKit + Bun for the admin UI). No `sveltekit` package exists in the concern library; practices are carried by the typescript-bun overrides above. |
| e2e-framework | e2e-playwright | shipped-default | e2e-playwright | Matches shipped default. Playwright suite exists under `ui/tests/e2e/` (*.spec.ts). Practices and gaps are recorded under e2e-playwright in Active Concerns and Project Overrides. |
| auth-provider | tailscale-localapi | operator-override | auth-local-sessions | Deviation from shipped default, governed by ADR-005 (Tailscale LocalAPI whois via tsnet; guest-mode fallback). No `tailscale-localapi` package exists in the concern library; practices recorded under security-owasp overrides. |
| datastore | sqlite-libsql + postgresql | assumption | — (slot defined, no default) | Recorded from ADR-003 (backing store architecture) and ADR-010 (physical storage and secondary indexes): embedded SQLite/libSQL plus PostgreSQL adapter. **Flagged for operator confirmation.** |
| deploy-target | self-hosted single binary + BYOC control plane | assumption | — (no default) | Recorded from FEAT-028 (unified single self-hosted binary) and FEAT-025 (BYOC control plane, ratified P1 by product owner 2026-06-10). **Flagged for operator confirmation.** |
| architecture-style | modular monolith (single unified binary) | assumption | — (no default; select on signal) | Recorded from FEAT-028 and ADR-017 (control plane): one binary composing the workspace crates as modules. **Flagged for operator confirmation.** |

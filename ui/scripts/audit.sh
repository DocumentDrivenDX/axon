#!/usr/bin/env bash
# Dependency audit gate for the admin UI (axon-70fc58ef).
#
# Fails on any advisory not listed below. Each ignore was present when the
# gate was added (2026-12-04), is fixed only in SvelteKit 3, and does not reach
# runtime: the UI is a static adapter-static build served by axum, with no
# remote functions, no use:enhance forms, and no cookie handling.
# Removal is tracked by axon-f065393a (SvelteKit 3 upgrade).
set -euo pipefail
cd "$(dirname "$0")/.."

ignores=(
	GHSA-3r8g-jcqq-3p5j # high: remote-function form parsing DoS (no remote functions)
	GHSA-6cf5-gc4q-fm3x # moderate: private query.batch collision (no remote functions)
	GHSA-pfhg-q3qv-9q6r # low: enhanced-form redirect (no use:enhance)
	GHSA-27mw-82g8-phjj # low: prerender cache-control XSS (build-time only, trusted sources)
	GHSA-pxg6-pf52-xh8x # low: cookie < 0.7 via kit (no cookie handling)
)

args=()
for id in "${ignores[@]}"; do
	args+=("--ignore=$id")
done

exec bun audit "${args[@]}"

#!/usr/bin/env bash
# Cloud Agent install script for the ACP monorepo.
# Prepares both SDKs (Python via uv, TypeScript via pnpm) and the system
# binaries the Python e2e suite spins up on demand (Redis + PostgreSQL).
# Must stay idempotent: it can run repeatedly against cached/partial state.
set -euo pipefail

cd "$(dirname "$0")/.."

# --- System packages -------------------------------------------------------
# The Python e2e tests use pytest-redis / pytest-postgresql, which launch
# their own ephemeral Redis and PostgreSQL instances. Only the binaries need
# to be present; no long-running service is required.
export DEBIAN_FRONTEND=noninteractive
sudo apt-get update -qq
sudo apt-get install -y -qq --no-install-recommends \
  redis-server postgresql postgresql-contrib curl ca-certificates

# pytest-postgresql needs the versioned server binaries (initdb/pg_ctl/postgres)
# on PATH; Debian/Ubuntu ships them under /usr/lib/postgresql/<ver>/bin.
for d in /usr/lib/postgresql/*/bin; do
  [ -d "$d" ] || continue
  for bin in initdb pg_ctl postgres pg_config; do
    [ -x "$d/$bin" ] && sudo ln -sf "$d/$bin" "/usr/local/bin/$bin"
  done
done

# --- uv (Python package manager) ------------------------------------------
if ! command -v uv >/dev/null 2>&1; then
  curl -LsSf https://astral.sh/uv/install.sh | sh
fi
export PATH="$HOME/.local/bin:$PATH"
sudo ln -sf "$HOME/.local/bin/uv" /usr/local/bin/uv
sudo ln -sf "$HOME/.local/bin/uvx" /usr/local/bin/uvx

# --- Python SDK ------------------------------------------------------------
# Sync from the workspace root so dev tooling declared in the root pyproject
# (pytest, pytest-asyncio, ruff, ...) is installed alongside the acp-sdk deps.
uv sync

# --- TypeScript SDK --------------------------------------------------------
corepack enable >/dev/null 2>&1 || true
(cd typescript && pnpm install --frozen-lockfile)

echo "ACP environment install complete."

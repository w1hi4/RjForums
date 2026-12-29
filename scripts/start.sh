#!/usr/bin/env bash
set -euo pipefail

# Starts the local Discourse dev server with the rj-college plugin loaded.
# Optional: copy .env.example to .env to pass SMTP settings without committing secrets.

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ENV_ARGS=()

if [ -f "$PROJECT_ROOT/.env" ]; then
  echo "Loading environment variables from .env (git-ignored)..."
  ENV_ARGS+=(--env-file "$PROJECT_ROOT/.env")
fi

docker start discourse_dev >/dev/null 2>&1 || true

exec docker exec \
  -u discourse:discourse \
  -w /src \
  -e RUBY_GLOBAL_METHOD_CACHE_SIZE=131072 \
  -e LD_PRELOAD=/usr/lib/libjemalloc.so \
  -e UNICORN_BIND_ALL=true \
  "${ENV_ARGS[@]}" \
  discourse_dev bin/dev

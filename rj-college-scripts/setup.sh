#!/usr/bin/env bash
set -euo pipefail

# Full reproducible setup for RjForums inside WSL2 Ubuntu 24.04 (or Linux).
# Clones Discourse into ~/discourse (never modifying Discourse core files),
# mounts plugins/rj-college, installs dependencies, migrates DBs, and applies
# college_setup.yml.

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PLUGIN_DIR="$PROJECT_ROOT/plugins/rj-college"
DISCOURSE_DIR="${DISCOURSE_DIR:-$HOME/discourse}"
DISCOURSE_COMMIT="${DISCOURSE_COMMIT:-61dc25d0}"
DATA_DIR="$DISCOURSE_DIR/data/postgres"

echo "Project root : $PROJECT_ROOT"
echo "Plugin dir   : $PLUGIN_DIR"
echo "Discourse dir: $DISCOURSE_DIR"

if [ ! -d "$DISCOURSE_DIR/.git" ]; then
  echo "Cloning Discourse into $DISCOURSE_DIR..."
  git clone --depth 1 https://github.com/discourse/discourse.git "$DISCOURSE_DIR"
  echo "Note: tested against Discourse commit $DISCOURSE_COMMIT."
fi

mkdir -p "$DATA_DIR"
rm -f "$DISCOURSE_DIR/plugins/rj-college"
ln -s "$PLUGIN_DIR" "$DISCOURSE_DIR/plugins/rj-college"

echo "Pulling Discourse Docker dev image..."
docker pull discourse/discourse_dev:release

if docker ps -a --format '{{.Names}}' | grep -qx discourse_dev; then
  echo "Recreating discourse_dev container (postgres data is preserved in $DATA_DIR)..."
  docker rm -f discourse_dev >/dev/null
fi

docker run -d \
  -p 127.0.0.1:8025:8025 \
  -p 127.0.0.1:3000:3000 \
  -p 127.0.0.1:9292:9292 \
  -p 127.0.0.1:9405:9405 \
  -v "$DATA_DIR:/shared/postgres_data:delegated" \
  -v "$DISCOURSE_DIR:/src:delegated" \
  -v "$PLUGIN_DIR:/src/plugins/rj-college:delegated" \
  -e UNICORN_BIND_ALL=true \
  --hostname=discourse \
  --name=discourse_dev \
  --restart=always \
  discourse/discourse_dev:release /sbin/boot

echo "Waiting for PostgreSQL..."
for _ in $(seq 1 30); do
  if docker exec -u discourse:discourse discourse_dev pg_isready -q 2>/dev/null; then
    echo "PostgreSQL is ready!"
    break
  fi
  sleep 2
done

echo "Installing Ruby gems and Node packages..."
docker exec -u discourse:discourse -w /src discourse_dev bundle install
docker exec -u discourse:discourse -w /src discourse_dev pnpm install

echo "Creating and migrating development & test databases..."
docker exec -u discourse:discourse -w /src discourse_dev bin/rake db:create
docker exec -u discourse:discourse -w /src discourse_dev bin/rake db:migrate
docker exec -u discourse:discourse -w /src -e RAILS_ENV=test -e LOAD_PLUGINS=1 discourse_dev bin/rake db:migrate

echo "Applying college forum settings, categories, and groups..."
docker cp "$PROJECT_ROOT/config/college_setup.yml" discourse_dev:/tmp/college_setup.yml
docker cp "$PROJECT_ROOT/scripts/configure_college.rb" discourse_dev:/tmp/configure_college.rb
docker exec -u discourse:discourse -w /src \
  -e COLLEGE_CONFIG_PATH=/tmp/college_setup.yml \
  discourse_dev bin/rails runner /tmp/configure_college.rb

echo ""
echo "Setup complete!"
echo "Next:"
echo "  1. Run: ./scripts/start.sh"
echo "  2. Open: http://localhost:3000"
echo "  3. Create your admin account on the setup page."

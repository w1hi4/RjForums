#!/usr/bin/env bash
set -euo pipefail

# Runs the automated RSpec test suite for plugins/rj-college.

exec docker exec \
  -u discourse:discourse \
  -w /src \
  -e RUBY_GLOBAL_METHOD_CACHE_SIZE=131072 \
  -e LD_PRELOAD=/usr/lib/libjemalloc.so \
  -e RAILS_ENV=test \
  -e LOAD_PLUGINS=1 \
  discourse_dev bin/rspec plugins/rj-college/spec --format documentation

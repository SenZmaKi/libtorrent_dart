#!/usr/bin/env bash
# Build and verify against the same Linux baseline locally and in CI.
set -euo pipefail
repo_dir=$(cd "$(dirname "$0")/.." && pwd)
platform=${LTD_DOCKER_PLATFORM:-}
if [[ -z "$platform" ]]; then
  case "$(uname -m)" in
    x86_64) platform=linux/amd64 ;;
    arm64|aarch64) platform=linux/arm64 ;;
    *) echo 'Unsupported architecture' >&2; exit 1 ;;
  esac
fi
case "$platform" in
  linux/amd64) architecture=x64 ;;
  linux/arm64) architecture=arm64 ;;
  *) echo "Unsupported Docker platform: $platform" >&2; exit 1 ;;
esac
version=$(awk '/^version:/ {print $2}' "$repo_dir/pubspec.yaml")
output_dir="$repo_dir/binaries/linux/$version/$architecture"
cache_dir="${CCACHE_DIR:-$HOME/.cache/ccache}"
mkdir -p "$output_dir" "$cache_dir"
image="libtorrent-dart-linux-22.04-$architecture"
docker build --platform "$platform" -f "$repo_dir/scripts/linux/Dockerfile" \
  -t "$image" "$repo_dir"
docker run --rm --platform "$platform" \
  -v "$repo_dir:/source:ro" -v "$output_dir:/output" -v "$cache_dir:/ccache" \
  -e CCACHE_DIR=/ccache -e LTD_BUILD_JOBS="${LTD_BUILD_JOBS:-2}" "$image"

# These OS images have no compiler, Boost, or OpenSSL development packages.
# The same session contract is exercised by both test and integration entry points.
for baseline in 22.04 24.04; do
  probe='runtime-probe-test'
  [[ "$baseline" == 24.04 ]] && probe=runtime-probe-integration
  docker run --rm --platform "$platform" --network none \
    -v "$output_dir:/payload:ro" "ubuntu:$baseline" \
    "/payload/$probe" /payload/libtorrent-rasterbar.so
done

#!/usr/bin/env bash
# This script runs inside the Ubuntu 22.04 builder; /source is read-only.
set -euo pipefail
case "$(uname -m)" in
  x86_64) architecture=x64 ;;
  aarch64) architecture=arm64 ;;
  *) echo 'Unsupported build architecture' >&2; exit 1 ;;
esac
version=$(awk '/^version:/ {print $2}' /source/pubspec.yaml)
# Compile on the container filesystem, avoiding slow Docker Desktop bind mounts.
tar -C /source -cf - CMakeLists.txt CMakePresets.json src thirdparty/libtorrent \
  | tar -C /work -xf -
ccache --set-config=max_size=1G
ccache --set-config=compression=true
cmake --preset "linux-$architecture" -DLTD_BINARY_LAYOUT_VERSION="$version"
cmake --build --preset "linux-$architecture" --parallel "${LTD_BUILD_JOBS:-2}"
cp "binaries/linux/$version/$architecture/libtorrent-rasterbar.so" /output/
python3 /source/scripts/linux/audit_binary.py /output/libtorrent-rasterbar.so \
  "$architecture" > /output/native-dependencies.json
cat /output/native-dependencies.json
for entry in test integration_test; do
  suffix='test'
  [[ "$entry" == integration_test ]] && suffix=integration
  cc -std=c11 -O2 -Wall -Wextra -Werror \
    "/source/$entry/native_runtime_probe.c" -ldl \
    -o "/output/runtime-probe-$suffix"
done
ccache --show-stats

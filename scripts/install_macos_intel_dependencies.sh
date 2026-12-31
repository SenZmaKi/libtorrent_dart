#!/usr/bin/env bash
# Homebrew no longer has Intel macOS bottles, and building Boost and ccache
# from source takes far longer than the library itself. Fetches the Boost
# headers and a ccache binary into the given directory instead. CMake, Ninja and
# OpenSSL come with GitHub's runner image.
set -euo pipefail

DESTINATION="${1:?Usage: $0 <directory>}"
BOOST_VERSION=1.92.0
BOOST_SHA256=5c1d40cb8e19adbf740a4ec2da35b3e58f3f5804b1dce44deb53df72193cbc6c
CCACHE_VERSION=4.14.4
CCACHE_SHA256=de1429cbcd37d761c5b01153aa99f6f7df7b9a6796d0bd6661bea72782954c72

mkdir -p "$DESTINATION/bin"
cd "$DESTINATION"

fetch() { # url sha256 file
  curl --fail --location --silent --show-error --retry 4 --retry-all-errors \
    --output "$3" "$1"
  echo "$2  $3" | shasum -a 256 -c -
}

BOOST_NAME="boost_${BOOST_VERSION//./_}"
fetch "https://archives.boost.io/release/$BOOST_VERSION/source/$BOOST_NAME.tar.bz2" \
  "$BOOST_SHA256" boost.tar.bz2
tar -xjf boost.tar.bz2 --strip-components 1 "$BOOST_NAME/boost"
test -f boost/version.hpp

CCACHE_NAME="ccache-$CCACHE_VERSION-darwin"
fetch "https://github.com/ccache/ccache/releases/download/v$CCACHE_VERSION/$CCACHE_NAME.tar.gz" \
  "$CCACHE_SHA256" ccache.tar.gz
tar -xzf ccache.tar.gz
cp "$CCACHE_NAME/ccache" bin/ccache
bin/ccache --version | head -n 1

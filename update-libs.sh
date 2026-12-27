#!/usr/bin/env bash
# update-libs.sh — fetch prebuilt libduckdb into src/thirdparty (or $DEST).
#
#   ./update-libs.sh [version]          e.g. ./update-libs.sh v2.0.1   (default: v1.5.6)
#   PLATFORMS=linux ./update-libs.sh v2.0.1
#   DEST=/some/dir ./update-libs.sh v2.0.1
#
# The version is pinned on purpose: "latest" would silently change every project that loads
# this folder through LIBDUCKDB_DIR. Everything is downloaded and unpacked in a temporary
# folder first; the destination is only touched once every platform succeeded.
set -euo pipefail
cd "$(dirname "$0")"

version=${1:-v1.5.6}
[[ $version == v* ]] || version="v$version"
dest=${DEST:-./src/thirdparty}
platforms=${PLATFORMS:-"linux macos windows"}
major=${version#v}
major=${major%%.*}
base="https://github.com/duckdb/duckdb/releases/download/${version}"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/out"

# DuckDB 2.x renamed the release files: libduckdb-*.zip became duckdb-shared-libs-*.tar.gz
asset() {
	if [ "$major" -ge 2 ]; then
		case $1 in
		linux) echo duckdb-shared-libs-linux-amd64.tar.gz ;;
		macos) echo duckdb-shared-libs-osx-universal.tar.gz ;;
		windows) echo duckdb-shared-libs-windows-amd64.tar.gz ;;
		esac
	else
		case $1 in
		linux) echo libduckdb-linux-amd64.zip ;;
		macos) echo libduckdb-osx-universal.zip ;;
		windows) echo libduckdb-windows-amd64.zip ;;
		esac
	fi
}

# pick <dir> <target> <candidate names...>: copy the first file found under dir to out/target
pick() {
	local dir=$1 target=$2 found=''
	shift 2
	for name in "$@"; do
		found=$(find "$dir" -name "$name" -type f | head -1)
		[ -n "$found" ] && break
	done
	if [ -z "$found" ]; then
		echo "error: none of [$*] found in the archive" >&2
		exit 1
	fi
	cp "$found" "$tmp/out/$target"
}

for p in $platforms; do
	a=$(asset "$p")
	if [ -z "$a" ]; then
		echo "error: unknown platform $p (use linux, macos, windows)" >&2
		exit 1
	fi
	echo "Downloading $base/$a"
	curl -fsSL --retry 3 --retry-delay 2 -o "$tmp/$a" "$base/$a"
	x="$tmp/x-$p"
	mkdir -p "$x"
	case $a in
	*.zip) unzip -q -o "$tmp/$a" -d "$x" ;;
	*.tar.gz) tar -xzf "$tmp/$a" -C "$x" ;;
	esac
	case $p in
	linux)
		pick "$x" libduckdb.so libduckdb.so
		pick "$x" duckdb.h duckdb.h
		;;
	macos) pick "$x" libduckdb.dylib libduckdb.dylib ;;
	windows) pick "$x" libduckdb.dll duckdb.dll libduckdb.dll ;;
	esac
done
echo "$version" >"$tmp/out/DUCKDB_VERSION"

mkdir -p "$dest"
mv -f "$tmp"/out/* "$dest/"
echo "Installed DuckDB $version into $dest: $(ls "$dest" | tr '\n' ' ')"

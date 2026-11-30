#!/usr/bin/env bash
# Low-resource docker build for weak machines, guarded by scripts/thermal-guard.sh.
#
# Usage: scripts/build-safe.sh <gradle tasks...>
# Env: IMAGE, ABIS, SAFE_MEM, SAFE_CPUS, SAFE_XMX, THERMAL_HIGH, THERMAL_LOW

set -euo pipefail

cd "$(dirname "$0")/.."

image="${IMAGE:-super-terminal-builder:latest}"
abis="${ABIS:-arm64-v8a}"
mem="${SAFE_MEM:-2g}"
cpus="${SAFE_CPUS:-2}"
xmx="${SAFE_XMX:-1g}"
name="super-terminal-build-$$"

[ "$#" -gt 0 ] || set -- assembleDebug

cleanup() {
    # Never leave a paused container behind (e.g. after Ctrl-C).
    docker unpause "$name" >/dev/null 2>&1 || true
    docker rm -f "$name" >/dev/null 2>&1 || true
    [ -n "${guard_pid:-}" ] && kill "$guard_pid" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

scripts/thermal-guard.sh "$name" "${THERMAL_HIGH:-85}" "${THERMAL_LOW:-70}" &
guard_pid=$!

docker run --rm --name "$name" \
    --user "$(id -u):$(id -g)" \
    --memory "$mem" --memory-swap "$mem" --cpus "$cpus" \
    -e HOME=/home/builder \
    -e GRADLE_USER_HOME=/home/builder/.gradle \
    -e GRADLE_OPTS="-Xmx256m -Dorg.gradle.jvmargs=-Xmx${xmx} -Dorg.gradle.workers.max=1 -Dkotlin.compiler.execution.strategy=in-process" \
    -v "$PWD:/src" \
    -v super-terminal-gradle:/home/builder/.gradle \
    -w /src \
    "$image" \
    ./gradlew "$@" -Psuperterminal.abis="$abis" --no-daemon --max-workers=1

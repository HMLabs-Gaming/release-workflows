#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cd "$TMP"
mkdir -p target
printf 'plugin jar\n' > target/plugin.jar
printf 'resource zip\n' > target/pack.zip
PROJECT_SLUG=hmt-sync RELEASE_VERSION=v1.2.3 ARTIFACTS_JSON='[{"path":"target/plugin.jar","loader":"universal"}]' bash "$ROOT/scripts/prepare-release-assets.sh"
test -f release-assets/hmt-sync-1.2.3-universal.jar
test -f release-assets/hmt-sync-universal.jar
test -f platform-assets/hmt-sync-1.2.3-universal.jar
PROJECT_SLUG=example-pack RELEASE_VERSION=2.0.0 ARTIFACTS_JSON='[{"path":"target/pack.zip"}]' bash "$ROOT/scripts/prepare-release-assets.sh"
test -f release-assets/example-pack-2.0.0.zip
test -f release-assets/example-pack.zip
test -f platform-assets/example-pack-2.0.0.zip

export GITHUB_OUTPUT="$TMP/outputs"
PROJECT_SLUG=legacy RELEASE_VERSION=1 ARTIFACTS_JSON='[{"path":"target/plugin.jar"}]' bash "$ROOT/scripts/prepare-release-assets.sh"
python3 - <<'PY'
import json
for line in open("outputs"):
    assert json.loads(line.split("=", 1)[1]) == [{"file":"*", "loader":"", "suffix":""}]
PY

: > "$GITHUB_OUTPUT"
PROJECT_SLUG=demo RELEASE_VERSION=v1 ARTIFACTS_JSON='[
  {"path":"target/plugin.jar","loader":"fabric","publish":{"modrinth":"fabric","curseforge":"fabric"}},
  {"path":"target/plugin.jar","loader":"neoforge","publish":{"modrinth":"neoforge"}},
  {"path":"target/plugin.jar","loader":"bukkit","publish":{"modrinth":["bukkit","spigot","paper","purpur"]}}
]' bash "$ROOT/scripts/prepare-release-assets.sh"
python3 - <<'PY'
import json
matrices = {key: json.loads(value) for key, value in (line.split("=", 1) for line in open("outputs"))}
fabric = {"file":"demo-1-fabric.jar", "loader":"fabric", "suffix":"-fabric"}
neo = {"file":"demo-1-neoforge.jar", "loader":"neoforge", "suffix":"-neoforge"}
bukkit = {"file":"demo-1-bukkit.jar", "loader":"bukkit\nspigot\npaper\npurpur", "suffix":"-bukkit"}
assert matrices == {"modrinth-matrix":[fabric, neo, bukkit], "curseforge-matrix":[fabric]}
PY
test -f release-assets/demo-bukkit.jar
test -f platform-assets/demo-1-bukkit.jar
if PROJECT_SLUG=bad RELEASE_VERSION=1 ARTIFACTS_JSON='[{"path":"target/plugin.jar","loader":"fabric","publish":{"modrinth":"*"}}]' bash "$ROOT/scripts/prepare-release-assets.sh"; then
  exit 1
fi

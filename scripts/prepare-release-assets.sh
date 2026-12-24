#!/usr/bin/env bash
set -Eeuo pipefail

: "${PROJECT_SLUG:?PROJECT_SLUG is required}"
: "${RELEASE_VERSION:?RELEASE_VERSION is required}"
: "${ARTIFACTS_JSON:?ARTIFACTS_JSON is required}"

python3 - <<'PY'
import json, os, pathlib, re, shutil

slug = os.environ["PROJECT_SLUG"].strip().lower()
version = os.environ["RELEASE_VERSION"].strip().removeprefix("v")
artifacts = json.loads(os.environ["ARTIFACTS_JSON"])
out = pathlib.Path("release-assets")
out.mkdir(parents=True, exist_ok=True)
platform_out = pathlib.Path("platform-assets")
platform_out.mkdir(parents=True, exist_ok=True)

def safe(value, label):
    if not re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*", value):
        raise SystemExit(f"Invalid {label}: {value!r}")
    return value

safe(slug, "project slug")
if not re.fullmatch(r"[0-9A-Za-z][0-9A-Za-z.+_-]*", version):
    raise SystemExit(f"Invalid release version: {version!r}")
if not isinstance(artifacts, list) or not artifacts:
    raise SystemExit("ARTIFACTS_JSON must be a non-empty JSON array")

publishers = ("modrinth", "curseforge")
routed = any(isinstance(item, dict) and "publish" in item for item in artifacts)
matrices = {key: [] for key in publishers}
seen = set()
for item in artifacts:
    if not isinstance(item, dict) or not item.get("path"):
        raise SystemExit("Each artifact must have a path")
    src = pathlib.Path(item["path"].replace("{version}", version))
    if not src.is_file():
        raise SystemExit(f"Artifact does not exist: {src}")
    loader = item.get("loader")
    if loader:
        safe(loader.lower(), "loader")
    ext = src.suffix
    if not ext:
        raise SystemExit(f"Artifact has no extension: {src}")
    if loader:
        names = [f"{slug}-{version}-{loader.lower()}{ext}", f"{slug}-{loader.lower()}{ext}"]
    else:
        names = [f"{slug}-{version}{ext}", f"{slug}{ext}"]
    if routed:
        targets = item.get("publish", {})
        if not isinstance(targets, dict) or targets.keys() - set(publishers):
            raise SystemExit("publish must map modrinth or curseforge to loader IDs")
        for publisher, value in targets.items():
            loader_ids = value if isinstance(value, list) else [value]
            if not loader_ids or any(
                not isinstance(loader_id, str) or not re.fullmatch(r"[a-z0-9_-]+", loader_id)
                for loader_id in loader_ids
            ):
                raise SystemExit(f"Invalid {publisher} loader ID")
            if not loader or not re.fullmatch(r"[a-zA-Z0-9]+", ext[1:]):
                raise SystemExit("Routed artifacts require a loader label and a simple extension")
            matrices[publisher].append(dict(file=names[0], loader="\n".join(loader_ids), suffix="-" + loader.lower()))
    for index, name in enumerate(names):
        if name in seen:
            raise SystemExit(f"Duplicate output filename: {name}")
        seen.add(name)
        shutil.copy2(src, out / name)
        if index == 0:
            shutil.copy2(src, platform_out / name)
        print(f"Prepared {out / name}")
if os.environ.get("GITHUB_OUTPUT"):
    with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as outputs:
        for publisher, rows in matrices.items():
            if not routed:
                rows = [dict(file="*", loader="", suffix="")]
            print(f"{publisher}-matrix={json.dumps(rows)}", file=outputs)
PY

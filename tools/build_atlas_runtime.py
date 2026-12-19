#!/usr/bin/env python3
"""Generate and verify the runtime representation of the canonical reference atlas."""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
from tempfile import NamedTemporaryFile

ROOT = Path(__file__).resolve().parents[1]
RUNTIME_NAME = "atlas_runtime.jsonl"
BLOCK_ROWS = 512
SHARED_FIELDS = frozenset((
    "unit_type", "country_assignment_reference_sha256", "source", "parent_id",
    "kind", "country_assignment_method", "parent_relationship", "province_id",
    "native_type", "raw_subtype", "country",
))


def _feature_columns(features):
    layouts, strings, rows = [], [], []
    layout_ids, string_ids = {}, {}
    for record in features:
        names = tuple(record)
        shared = tuple(index for index, name in enumerate(names)
                       if name in SHARED_FIELDS and isinstance(record[name], str))
        layout = (names, shared)
        if layout not in layout_ids:
            layout_ids[layout] = len(layouts)
            layouts.append(layout)
        values = list(record.values())
        for index in shared:
            value = values[index]
            if value not in string_ids:
                string_ids[value] = len(strings)
                strings.append(value)
            values[index] = string_ids[value]
        rows.append([layout_ids[layout], *values])
    return layouts, strings, rows


def _encoded_lines(source_bytes: bytes, atlas: dict):
    def encode(value):
        line = json.dumps(value, ensure_ascii=False, separators=(",", ":"), allow_nan=False)
        return line.encode("utf-8") + b"\n"

    layouts, strings, features = _feature_columns(atlas["features"])
    body = [encode({
        "arrays": {key: len(value) for key, value in atlas.items() if isinstance(value, list)},
        "fields": list(atlas),
    }), encode(layouts), encode(strings)]
    for key, value in atlas.items():
        if isinstance(value, list):
            sequence = features if key == "features" else value
            for start in range(0, len(sequence), BLOCK_ROWS):
                body.append(encode([key, sequence[start : start + BLOCK_ROWS]]))
        else:
            body.append(encode([key, value]))
    checksum = hashlib.sha256()
    for line in body:
        checksum.update(line)
    yield encode({
        "format": 1,
        "source_sha256": hashlib.sha256(source_bytes).hexdigest(),
        "body_sha256": checksum.hexdigest(),
    })
    yield from body


def verify_runtime(path: Path, source_bytes: bytes, atlas: dict) -> bool:
    if not path.is_file():
        return False
    with path.open("rb") as stream:
        return all(stream.readline() == line for line in _encoded_lines(source_bytes, atlas)) and not stream.read(1)


def write_runtime(path: Path, source_bytes: bytes, atlas: dict) -> None:
    if verify_runtime(path, source_bytes, atlas):
        return
    with NamedTemporaryFile(mode="wb", dir=path.parent, prefix=path.name + ".", suffix=".tmp", delete=False) as stream:
        temporary = Path(stream.name)
    try:
        with temporary.open("wb") as stream:
            stream.writelines(_encoded_lines(source_bytes, atlas))
        temporary.replace(path)
    finally:
        temporary.unlink(missing_ok=True)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Verify the generated payload against atlas.json")
    args = parser.parse_args()
    root = ROOT / "data"
    source = (root / "atlas.json").read_bytes()
    atlas = json.loads(source)
    destination = root / RUNTIME_NAME
    if args.check:
        if not verify_runtime(destination, source, atlas):
            parser.exit(1, "Runtime atlas is missing or stale. Run tools/build_atlas_runtime.py.\n")
    else:
        write_runtime(destination, source, atlas)
    print(f"{destination.name}: {len(atlas['features'])} features, {destination.stat().st_size} bytes")


if __name__ == "__main__":
    main()

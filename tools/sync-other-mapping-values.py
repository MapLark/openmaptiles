#!/usr/bin/env python3
from __future__ import annotations

import re
from pathlib import Path


WATCHED_KEYS = {
    "amenity",
    "emergency",
    "power",
    "natural",
    "shop",
    "tourism",
    "leisure",
    "office",
    "man_made",
    "railway",
    "route",
    "barrier",
    "aeroway",
}

KEY_LINE_RE = re.compile(r"^(\s*)([a-z_]+):\s*$")
LIST_ITEM_RE = re.compile(r"^\s*-\s*(.+?)\s*$")
OTHER_KEY_LINE_RE = re.compile(r"^  ([a-z_]+):\s*$")
OTHER_LIST_LINE_RE = re.compile(r"^    -\s*(.+?)\s*$")


def indent_of(line: str) -> int:
    return len(line) - len(line.lstrip(" "))


def normalize_value(raw: str) -> str:
    value = raw.split("#", 1)[0].strip()
    if value.endswith(","):
        value = value[:-1].rstrip()
    if (value.startswith("\"") and value.endswith("\"")) or (
        value.startswith("'") and value.endswith("'")
    ):
        value = value[1:-1].strip()
    return value


def collect_deny_values(mapping_file: Path) -> set[tuple[str, str]]:
    deny: set[tuple[str, str]] = set()
    current_key: str | None = None
    current_key_indent = -1

    for line in mapping_file.read_text(encoding="utf-8").splitlines():
        key_match = KEY_LINE_RE.match(line)
        if key_match:
            key_indent = len(key_match.group(1))
            key = key_match.group(2)
            if key in WATCHED_KEYS:
                current_key = key
                current_key_indent = key_indent
                continue

        if current_key is not None:
            if line.strip() and indent_of(line) <= current_key_indent:
                current_key = None
                current_key_indent = -1
            else:
                value_match = LIST_ITEM_RE.match(line)
                if value_match:
                    value = normalize_value(value_match.group(1))
                    if value:
                        deny.add((current_key, value))

    return deny


def sync_other_mapping(other_mapping: Path, deny: set[tuple[str, str]]) -> int:
    lines = other_mapping.read_text(encoding="utf-8").splitlines(keepends=True)
    out_lines: list[str] = []
    in_other_mapping = False
    current_key: str | None = None
    removed = 0

    for line in lines:
        if line.strip() == "def_other_mapping: &other_mapping":
            in_other_mapping = True
            current_key = None
            out_lines.append(line)
            continue

        if in_other_mapping and line.startswith("tables:"):
            in_other_mapping = False
            current_key = None
            out_lines.append(line)
            continue

        if in_other_mapping:
            key_match = OTHER_KEY_LINE_RE.match(line)
            if key_match:
                current_key = key_match.group(1)
                out_lines.append(line)
                continue

            if current_key in WATCHED_KEYS:
                value_match = OTHER_LIST_LINE_RE.match(line)
                if value_match:
                    value = normalize_value(value_match.group(1))
                    if (current_key, value) in deny:
                        removed += 1
                        continue

        out_lines.append(line)

    other_mapping.write_text("".join(out_lines), encoding="utf-8")
    return removed


def main() -> None:
    root_dir = Path(__file__).resolve().parents[1]
    other_mapping = root_dir / "layers" / "other" / "mapping.yaml"

    deny: set[tuple[str, str]] = set()
    for mapping_file in sorted((root_dir / "layers").glob("*/mapping.yaml")):
        if mapping_file == other_mapping:
            continue
        deny |= collect_deny_values(mapping_file)

    removed = sync_other_mapping(other_mapping, deny)
    print(
        f"Updated {other_mapping} by removing {removed} value(s) already present in other layer mappings."
    )


if __name__ == "__main__":
    main()
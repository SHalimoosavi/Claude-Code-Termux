#!/usr/bin/env python3
"""Dependency-free SVG policy lint for repository-owned visual assets."""
from __future__ import annotations
import re
import sys
from pathlib import Path

MAX_BYTES = 100 * 1024
ALLOWED_XMLNS = {"http://www.w3.org/2000/svg", "http://www.w3.org/1999/xlink"}
FORBIDDEN_TAG = re.compile(r"<\s*(?:script|foreignObject|image)\b", re.IGNORECASE)
IMPORT_RULE = re.compile(r"@import\b", re.IGNORECASE)
EVENT_HANDLER = re.compile(r"\bon[a-z][a-z0-9:_-]*\s*=", re.IGNORECASE)
HTTP_URL = re.compile(r"https?://", re.IGNORECASE)
XMLNS_ATTR = re.compile(r"\bxmlns(?::[A-Za-z_][\w.-]*)?\s*=\s*(['\"])(.*?)\1", re.IGNORECASE)
REFERENCE = re.compile(r"(?:\b(?:xlink:)?href\s*=\s*(['\"])(.*?)\1)|(?:\burl\(\s*(['\"]?)(.*?)\3\s*\))", re.IGNORECASE)
TITLE = re.compile(r"<\s*title(?:\s|>)", re.IGNORECASE)
REDUCED_MOTION = re.compile(r"prefers-reduced-motion", re.IGNORECASE)

def lint_file(path: Path) -> list[str]:
    violations = []
    try:
        raw = path.read_bytes()
        content = raw.decode("utf-8")
    except (OSError, UnicodeDecodeError) as exc:
        return [f"{path}: cannot read UTF-8 SVG ({exc})"]
    if len(raw) > MAX_BYTES:
        violations.append(f"{path}: file exceeds 100 KB ({len(raw)} bytes)")
    if FORBIDDEN_TAG.search(content):
        violations.append(f"{path}: forbidden element (<script>, <foreignObject>, or <image>)")
    if IMPORT_RULE.search(content):
        violations.append(f"{path}: CSS @import is forbidden")
    if EVENT_HANDLER.search(content):
        violations.append(f"{path}: inline on*= event handler is forbidden")
    masked = list(content)
    for match in XMLNS_ATTR.finditer(content):
        if match.group(2) in ALLOWED_XMLNS:
            masked[match.start():match.end()] = " " * (match.end() - match.start())
        else:
            violations.append(f"{path}: unapproved XML namespace URL: {match.group(2)}")
    if HTTP_URL.search("".join(masked)):
        violations.append(f"{path}: HTTP(S) URL outside the allowed xmlns namespace URLs")
    for match in REFERENCE.finditer(content):
        value = match.group(2) if match.group(2) is not None else match.group(4)
        value = value.strip()
        if value and not value.startswith("#") and value not in ALLOWED_XMLNS:
            violations.append(f"{path}: external href/url() reference: {value}")
    if not TITLE.search(content):
        violations.append(f"{path}: missing <title>")
    if not path.name.endswith("-static.svg") and not REDUCED_MOTION.search(content):
        violations.append(f"{path}: animated SVG lacks a prefers-reduced-motion rule")
    return violations

def main() -> int:
    if len(sys.argv) != 2:
        print("Usage: python3 scripts/lint_assets.py <svg-directory>", file=sys.stderr)
        return 2
    directory = Path(sys.argv[1])
    if not directory.is_dir():
        print(f"FAIL {directory}: not a directory", file=sys.stderr)
        return 2
    files = sorted(directory.glob("*.svg"))
    if not files:
        print(f"FAIL {directory}: no top-level SVG files found", file=sys.stderr)
        return 1
    failures = 0
    for path in files:
        issues = lint_file(path)
        if issues:
            for issue in issues:
                print(f"FAIL {issue}")
                failures += 1
        else:
            print(f"PASS {path}: SVG policy checks passed")
    print(f"SVG lint: {len(files)} file(s), {failures} violation(s)")
    return 1 if failures else 0

if __name__ == "__main__":
    raise SystemExit(main())

#!/usr/bin/env python3
"""Validate Claude Code project settings without third-party dependencies."""
from __future__ import annotations
import argparse
import json
import sys
from pathlib import Path, PurePosixPath
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_SETTINGS = ROOT / ".claude" / "settings.json"
FIXTURE_DIR = ROOT / "scripts" / "fixtures" / "settings-policy-bad"
INTERPRETERS = {"python", "python2", "python3", "node", "awk", "sed"}
CREDENTIAL_MARKERS = ("anthropic_auth_token", "environ", ".env", "hosts.yml", "settings.json", "claude.env")
FORBIDDEN_MODES = {"bypasspermissions", "acceptall", "acceptallpermissions", "yolo", "skippermissions", "dangerouslyskippermissions"}
MODE_KEYS = {"mode", "defaultmode", "permissionmode"}
BYPASS_KEYS = {"bypasspermissions", "dangerouslyskippermissions", "acceptall", "acceptallpermissions", "allowalltools"}

def normalise(value: str) -> str:
    return "".join(ch for ch in value.lower() if ch.isalnum())

def find_forbidden_modes(value: Any, path: str = "$") -> list[str]:
    problems: list[str] = []
    if isinstance(value, dict):
        for key, child in value.items():
            key_norm = normalise(str(key))
            child_path = f"{path}.{key}"
            if key_norm in MODE_KEYS and isinstance(child, str) and normalise(child) in FORBIDDEN_MODES:
                problems.append(f"{child_path}: bypass/accept-all permission mode is forbidden")
            if key_norm in BYPASS_KEYS and child is True:
                problems.append(f"{child_path}: bypass/accept-all permission mode is forbidden")
            problems.extend(find_forbidden_modes(child, child_path))
    elif isinstance(value, list):
        for index, child in enumerate(value):
            problems.extend(find_forbidden_modes(child, f"{path}[{index}]"))
    return problems

def broad_interpreter_rule(rule: str) -> str | None:
    if not rule.startswith("Bash(") or not rule.endswith(")"):
        return None
    command = rule[5:-1].strip()
    if not command:
        return None
    executable = command.split(None, 1)[0]
    interpreter = PurePosixPath(executable).name.lower()
    if interpreter not in INTERPRETERS:
        return None
    if any(marker in command.lower() for marker in CREDENTIAL_MARKERS):
        return None
    return interpreter

def validate_settings(data: Any) -> list[str]:
    errors: list[str] = []
    if not isinstance(data, dict):
        return ["settings root must be a JSON object"]
    permissions = data.get("permissions")
    if not isinstance(permissions, dict):
        return ["permissions must be a JSON object"]
    if "allow" in permissions:
        errors.append("permissions.allow: allow lists are not permitted")
    deny = permissions.get("deny")
    if not isinstance(deny, list) or not deny:
        errors.append("permissions.deny: a non-empty deny list is required")
        deny = []
    elif any(not isinstance(rule, str) or not rule.strip() for rule in deny):
        errors.append("permissions.deny: every entry must be a non-empty string")
    seen: set[str] = set()
    duplicates: set[str] = set()
    for rule in deny:
        if not isinstance(rule, str):
            continue
        if rule in seen:
            duplicates.add(rule)
        seen.add(rule)
        broad = broad_interpreter_rule(rule)
        if broad:
            errors.append(f"permissions.deny: bare {broad} interpreter denial lacks a credential-specific argument")
    if duplicates:
        errors.append("permissions.deny: duplicate entries: " + ", ".join(sorted(duplicates)))
    errors.extend(find_forbidden_modes(data))
    return errors

def validate_file(path: Path) -> list[str]:
    try:
        raw = path.read_text(encoding="utf-8")
    except (OSError, UnicodeError) as exc:
        return [f"cannot read settings file: {exc}"]
    try:
        data = json.loads(raw)
    except json.JSONDecodeError as exc:
        return [f"invalid JSON: {exc.msg} at line {exc.lineno}, column {exc.colno}"]
    return validate_settings(data)

def run_self_test() -> int:
    expected = {
        "invalid-json.json": "invalid JSON",
        "missing-deny.json": "non-empty deny list",
        "allow-list.json": "allow lists are not permitted",
        "bypass-mode.json": "bypass/accept-all permission mode",
        "duplicate-deny.json": "duplicate entries",
        "blanket-interpreters.json": "bare ",
    }
    failures = 0
    for filename, expected_text in expected.items():
        errors = validate_file(FIXTURE_DIR / filename)
        joined = "\n".join(errors).lower()
        if not errors or expected_text.lower() not in joined:
            print(f"FAIL self-test: {filename} did not trigger {expected_text}")
            failures += 1
            continue
        if filename == "blanket-interpreters.json":
            missing = [name for name in ("python", "node", "awk", "sed") if f"bare {name} interpreter" not in joined]
            if missing:
                print(f"FAIL self-test: missed blanket interpreter rule(s): {', '.join(missing)}")
                failures += 1
                continue
        print(f"PASS self-test: rejected {filename} for the expected reason")
    if failures:
        print(f"Settings policy self-test: {failures} failure(s)")
        return 1
    print(f"Settings policy self-test: {len(expected)} negative fixture(s) rejected")
    return 0

def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("settings", nargs="?", type=Path, default=DEFAULT_SETTINGS)
    parser.add_argument("--self-test", action="store_true", help="run negative fixtures")
    args = parser.parse_args()
    if args.self_test:
        return run_self_test()
    errors = validate_file(args.settings)
    if errors:
        for error in errors:
            print(f"FAIL {args.settings}: {error}", file=sys.stderr)
        return 1
    print(f"PASS {args.settings}: Claude Code settings policy checks passed")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())

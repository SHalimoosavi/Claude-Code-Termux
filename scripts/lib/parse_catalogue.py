#!/usr/bin/env python3
"""Parse a FreeLLMAPI-style model catalogue without assuming optional fields."""
import collections
import json
import re
import sys


def main():
    if len(sys.argv) != 2:
        print("COULD_NOT_PARSE")
        return 0
    try:
        with open(sys.argv[1], encoding="utf-8") as stream:
            obj = json.load(stream)
        if not isinstance(obj, dict) or not isinstance(obj.get("data"), list):
            raise ValueError("expected top-level data array")
        data = obj["data"]
    except Exception:
        print("COULD_NOT_PARSE")
        return 0

    if not data:
        print("EMPTY")
        return 0

    # Validate the required catalogue structure before reporting any counts.
    # Optional metadata is deliberately ignored: FreeLLMAPI entries are heterogeneous.
    if any(not isinstance(item, dict) for item in data):
        print("COULD_NOT_PARSE")
        return 0
    if any("available" in item and not isinstance(item["available"], bool) for item in data):
        print("COULD_NOT_PARSE")
        return 0

    available = 0
    unavailable = 0
    missing_available = 0
    missing_reason = 0
    missing_execution = 0
    reasons = collections.Counter()
    ids = []

    for item in data:
        if "available" not in item:
            missing_available += 1
            continue
        if "unavailable_reason" not in item:
            missing_reason += 1
        if "execution_status" not in item:
            missing_execution += 1
        if item["available"]:
            available += 1
            ident = item.get("id")
            if isinstance(ident, str) and re.fullmatch(r"[A-Za-z0-9._:/-]{1,160}", ident):
                ids.append(ident)
        else:
            unavailable += 1
            reason = item.get("unavailable_reason")
            if isinstance(reason, str) and re.fullmatch(r"[A-Za-z0-9_.-]{1,80}", reason):
                reasons[reason] += 1
            else:
                reasons["unspecified"] += 1

    print(
        f"COUNTS total={len(data)} available={available} unavailable={unavailable} "
        f"missing_available={missing_available} missing_unavailable_reason={missing_reason} "
        f"missing_execution_status={missing_execution}"
    )
    for reason, count in sorted(reasons.items()):
        print(f"REASON {reason}={count}")
    for ident in sorted(set(ids)):
        print(f"MODEL {ident}")
    if missing_available:
        print("MISSING_AVAILABLE")
    elif available:
        print("HAS_AVAILABLE")
    else:
        print("NONE_AVAILABLE")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

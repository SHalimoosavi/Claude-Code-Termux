#!/usr/bin/env python3
"""Parse OpenAI-style and Anthropic-style model catalogue responses."""
import collections
import json
import re
import sys


def load_catalogue(path):
    with open(path, encoding="utf-8") as stream:
        value = json.load(stream)
    if not isinstance(value, dict) or not isinstance(value.get("data"), list):
        raise ValueError("expected top-level data array")
    data = value["data"]
    if any(not isinstance(item, dict) for item in data):
        raise ValueError("catalogue entries must be objects")
    return value, data


def main():
    if len(sys.argv) != 2:
        print("COULD_NOT_PARSE")
        return 0
    try:
        obj, data = load_catalogue(sys.argv[1])
    except Exception:
        print("COULD_NOT_PARSE")
        return 0

    if not data:
        print("EMPTY")
        return 0

    # OpenAI-style catalogues may omit availability on individual entries.
    availability_fields = [item["available"] for item in data if "available" in item]
    if availability_fields:
        if any(not isinstance(value, bool) for value in availability_fields):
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

    # Anthropic-style list responses report model metadata, not availability.
    required = ("type", "id", "display_name", "created_at")
    if all(all(key in item for key in required) for item in data):
        if "has_more" in obj and not isinstance(obj["has_more"], bool):
            print("COULD_NOT_PARSE")
            return 0
        fields = [f"count={len(data)}", "availability=not_reported"]
        if "has_more" in obj:
            fields.append(f"has_more={str(obj['has_more']).lower()}")
            if obj["has_more"]:
                fields.append("paginated=true")
        print("ANTHROPIC_STYLE " + " ".join(fields))
        return 0

    print("COULD_NOT_PARSE")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

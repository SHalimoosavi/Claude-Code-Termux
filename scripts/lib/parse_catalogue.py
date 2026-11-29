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

    # OpenAI-style catalogues expose an explicit boolean availability field.
    if all(isinstance(item.get("available"), bool) for item in data):
        available = 0
        unavailable = 0
        missing_reason = 0
        missing_execution = 0
        reasons = collections.Counter()
        ids = []
        for item in data:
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
            f"missing_available=0 missing_unavailable_reason={missing_reason} "
            f"missing_execution_status={missing_execution}"
        )
        for reason, count in sorted(reasons.items()):
            print(f"REASON {reason}={count}")
        for ident in sorted(set(ids)):
            print(f"MODEL {ident}")
        print("HAS_AVAILABLE" if available else "NONE_AVAILABLE")
        return 0

    # Anthropic-style list responses have metadata but do not report availability.
    required = ("type", "id", "display_name", "created_at")
    if (
        all(all(key in item for key in required) for item in data)
        and "has_more" in obj
        and isinstance(obj["has_more"], bool)
    ):
        fields = [f"count={len(data)}", "availability=not_reported", f"has_more={str(obj['has_more']).lower()}"]
        if obj["has_more"]:
            fields.append("paginated=true")
        print("ANTHROPIC_STYLE " + " ".join(fields))
        return 0

    print("COULD_NOT_PARSE")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

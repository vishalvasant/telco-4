#!/usr/bin/env python3
"""
Sync jira_import.csv to Jira via MCP/JIRA Flask API (port 5000).

Usage:
  python3 jira_sync_from_csv.py --csv path/to/jira_import.csv
  python3 jira_sync_from_csv.py --csv ... --dry-run
  python3 jira_sync_from_csv.py --csv ... --limit 7
  python3 jira_sync_from_csv.py --csv ... --epic "Platform Setup & Database"
"""

from __future__ import annotations

import argparse
import csv
import json
import sys
import time
import urllib.error
import urllib.request
from datetime import date
from pathlib import Path


def build_description(row: dict) -> str:
    desc = row.get("Description", "") or ""
    extras = []
    for label, key in [
        ("Epic", "Epic Name"),
        ("Parent Story", "Parent"),
        ("Priority", "Priority"),
        ("Labels", "Labels"),
        ("Story Points", "Story Points"),
        ("Components", "Components"),
    ]:
        val = (row.get(key) or "").strip()
        if val:
            extras.append(f"{label}: {val}")
    if extras:
        desc = desc + "\n\n---\n" + "\n".join(extras)
    return desc


def api_post(api_base: str, payload: dict) -> dict:
    url = f"{api_base.rstrip('/')}/create"
    req = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=60) as resp:
        return json.loads(resp.read().decode())


def health_check(api_base: str) -> dict:
    url = f"{api_base.rstrip('/')}/"
    with urllib.request.urlopen(url, timeout=10) as resp:
        return json.loads(resp.read().decode())


def load_rows(csv_path: Path, epic_filter: str | None) -> list[dict]:
    rows = []
    with csv_path.open(newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            if epic_filter and row.get("Epic Name") != epic_filter and row.get("Summary") != epic_filter:
                if row.get("Issue Type") != "Epic" or row.get("Summary") != epic_filter:
                    if epic_filter not in (row.get("Epic Name") or ""):
                        continue
            rows.append(row)
    return rows


def order_rows(rows: list[dict]) -> list[dict]:
    type_order = {"Epic": 0, "Story": 1, "Task": 2}
    return sorted(rows, key=lambda r: (type_order.get(r.get("Issue Type", ""), 9), rows.index(r)))


def main() -> int:
    parser = argparse.ArgumentParser(description="Sync Jira CSV via MCP HTTP API")
    parser.add_argument("--csv", required=True, type=Path, help="Path to jira_import.csv")
    parser.add_argument("--api", default="http://127.0.0.1:5000", help="JIRA MCP base URL")
    parser.add_argument("--dry-run", action="store_true", help="Print actions only")
    parser.add_argument("--limit", type=int, default=0, help="Max issues to create (0 = all)")
    parser.add_argument("--epic", default="", help="Sync only one epic and its children")
    parser.add_argument("--delay", type=float, default=0.5, help="Seconds between creates")
    parser.add_argument(
        "--report",
        type=Path,
        default=None,
        help="Sync report path (default: csv dir/jira_sync_report.md)",
    )
    args = parser.parse_args()

    if not args.csv.exists():
        print(f"CSV not found: {args.csv}", file=sys.stderr)
        return 1

    try:
        health = health_check(args.api)
        if "running" not in health.get("status", "").lower():
            print(f"JIRA MCP unhealthy: {health}", file=sys.stderr)
            return 1
        print(f"JIRA OK — project {health.get('project_key')}")
    except Exception as e:
        print(f"Cannot reach JIRA MCP at {args.api}: {e}", file=sys.stderr)
        return 1

    rows = load_rows(args.csv, args.epic or None)
    rows = order_rows(rows)
    if args.limit > 0:
        rows = rows[: args.limit]

    epic_map: dict[str, str] = {}
    story_map: dict[str, str] = {}
    created: list[dict] = []
    failed: list[dict] = []

    for row in rows:
        issue_type = row["Issue Type"]
        summary = row["Summary"]
        payload = {
            "summary": summary,
            "description": build_description(row),
            "type": issue_type,
        }
        if args.dry_run:
            print(f"DRY  [{issue_type}] {summary[:70]}")
            continue
        try:
            body = api_post(args.api, payload)
            key = body["key"]
            url = body.get("url", "")
            if issue_type == "Epic":
                epic_map[row["Epic Name"]] = key
                epic_map[summary] = key
            elif issue_type == "Story":
                story_map[summary] = key
            created.append({"type": issue_type, "key": key, "url": url, "summary": summary})
            print(f"OK   {key}  [{issue_type}] {summary[:60]}")
            time.sleep(args.delay)
        except urllib.error.HTTPError as e:
            err = e.read().decode()
            failed.append({"summary": summary, "error": err[:300]})
            print(f"FAIL [{issue_type}] {summary[:50]} — {err[:120]}", file=sys.stderr)
        except Exception as e:
            failed.append({"summary": summary, "error": str(e)})
            print(f"FAIL [{issue_type}] {summary[:50]} — {e}", file=sys.stderr)

    report_path = args.report or (args.csv.parent / "jira_sync_report.md")
    key_map_path = args.csv.parent / "jira_key_map.json"

    if not args.dry_run:
        key_map = {**epic_map, **story_map}
        key_map_path.write_text(json.dumps(key_map, indent=2), encoding="utf-8")

        lines = [
            f"# Jira Sync Report — {date.today().isoformat()}",
            "",
            f"**CSV:** `{args.csv}`",
            f"**API:** `{args.api}`",
            f"**Project:** {health.get('project_key')}",
            "",
            f"## Summary",
            f"- Created: {len(created)}",
            f"- Failed: {len(failed)}",
            "",
            "## Created",
            "| Key | Type | Summary |",
            "|-----|------|---------|",
        ]
        for c in created:
            lines.append(f"| {c['key']} | {c['type']} | {c['summary'][:80]} |")
        if failed:
            lines.extend(["", "## Failures", "| Summary | Error |", "|---------|-------|"])
            for f in failed:
                lines.append(f"| {f['summary'][:60]} | {f['error'][:80]} |")
        report_path.write_text("\n".join(lines) + "\n", encoding="utf-8")
        print(f"\nReport: {report_path}")
        print(f"Key map: {key_map_path}")

    return 0 if not failed else 2


if __name__ == "__main__":
    sys.exit(main())

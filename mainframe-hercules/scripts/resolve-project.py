#!/usr/bin/env python3
"""Resolve Hercules registry entry to docker compose .env values."""

from __future__ import annotations

import json
import sys
from pathlib import Path

EMU_ROOT = Path(__file__).resolve().parents[1]
WORKSPACE = EMU_ROOT.parent
REGISTRY = EMU_ROOT / "registry.json"


def q(value: str) -> str:
    return '"' + str(value).replace('"', '\\"') + '"'


def die(msg: str) -> None:
    print(msg, file=sys.stderr)
    sys.exit(1)


def main() -> None:
    if len(sys.argv) < 2:
        die("usage: resolve-project.py <project-id>")

    project_id = sys.argv[1].lower()
    data = json.loads(REGISTRY.read_text(encoding="utf-8"))
    projects = data.get("projects", {})
    if project_id not in projects:
        die(f"Unknown project '{project_id}'. Known: {', '.join(sorted(projects))}")

    proj = projects[project_id]
    project_mount = (EMU_ROOT / proj["projectDir"]).resolve()
    if not project_mount.is_dir():
        die(f"Project mount not found: {project_mount}")

    ports = data.get("defaultPorts", {})
    creds = data.get("mvsCredentials", {})

    lines = [
        f"MFHERC_PROJECT={project_id}",
        f"MFHERC_MVS_IMAGE={q(data.get('mvsImage', 'mhardingdk/mvs:tk5'))}",
        f"MFHERC_PROJECT_MOUNT={q(project_mount)}",
        f"MFHERC_PORT_3270={ports.get('tn3270', 3270)}",
        f"MFHERC_PORT_HTTP={ports.get('herculesHttp', 8038)}",
        f"MFHERC_PORT_MVSHTTP={ports.get('mvsHttpd', 8081)}",
        f"MFHERC_PORT_JESRDR={ports.get('jesReader', 3505)}",
        f"MFHERC_DISPLAY_NAME={q(proj.get('displayName', project_id))}",
        f"MFHERC_HLQ={q(proj.get('hlq', project_id.upper()))}",
        f"MFHERC_COMPAT={q(proj.get('compatibility', 'unknown'))}",
        f"MFHERC_MVS_USER={q(creds.get('user', 'HERC01'))}",
        f"MFHERC_MVS_PASSWORD={q(creds.get('password', 'CUL8TR'))}",
        f"MFHERC_BOOT_WAIT={data.get('bootWaitSeconds', 120)}",
    ]
    print("\n".join(lines))


if __name__ == "__main__":
    main()

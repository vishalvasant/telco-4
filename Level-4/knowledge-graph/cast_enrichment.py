#!/usr/bin/env python3
"""Enrich Level-4 knowledge graph with CAST Imaging delivery results."""

from __future__ import annotations

import hashlib
import json
import re
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

PROJECT_ROOT = Path(__file__).resolve().parent.parent
CAST_ROOT = PROJECT_ROOT / "cast-delivery" / "cast-results" / "TELCO-TIER4"

EXT_NODE_TYPE = {
    "cbl": "CobolProgram",
    "jcl": "JclJob",
    "cpy": "Copybook",
    "bms": "BmsMap",
    "asm": "AssemblerProgram",
    "rexx": "RexxScript",
    "sql": "Db2Ddl",
    "pli": "SourceArtifact",
}

# Known anti-patterns → CAST ISO rule IDs (from CategoriesSummary / resultByFile)
ANTI_PATTERN_RULES: dict[str, list[int]] = {
    "ap_alter": [5062],
    "telrat01_alter": [5062],
    "ap_fallthrough": [5080, 7290],
    "ap_dead_code": [7290],
    "ap_circular": [5062],  # dynamic CALL often co-occurs with ALTER/GOTO complexity
    "ap_dynamic_call": [7754],
}


def _cid(prefix: str, *parts: str) -> str:
    raw = ":".join([prefix, *parts])
    return raw if len(raw) < 120 else f"{prefix}:{hashlib.sha256(raw.encode()).hexdigest()[:16]}"


def _latest_cast_run() -> Path | None:
    if not CAST_ROOT.exists():
        return None
    runs = sorted([p for p in CAST_ROOT.iterdir() if p.is_dir()], key=lambda p: p.name, reverse=True)
    if not runs:
        return None
    deep = runs[0] / "deep-analysis" / "deep-analysis"
    return runs[0] if deep.exists() else None


def _norm_repo_path(container_path: str) -> str:
    p = container_path.replace("/home/carl/extras/source/", "")
    return f"TELCO-MAINFRAME-DEMO-TIER4/{p}" if p and not p.startswith("TELCO") else p


def _stem(filename: str) -> str:
    return filename.rsplit(".", 1)[0].upper()


def _index_nodes(nodes: list[dict[str, Any]]) -> dict[str, list[str]]:
    """Map artifact name (program/job/file stem) → node ids."""
    by_name: dict[str, list[str]] = {}
    for n in nodes:
        name = n.get("name", "")
        ntype = n.get("type", "")
        meta = n.get("metadata") or {}
        keys = {name.upper()}
        if meta.get("program_id"):
            keys.add(str(meta["program_id"]).upper())
        if ntype == "File" and name:
            keys.add(_stem(name))
        for key in keys:
            by_name.setdefault(key, []).append(n["id"])
    return by_name


def _pick_target(by_name: dict[str, list[str]], stem: str, prefer_types: set[str], nodes_by_id: dict) -> str | None:
    candidates = by_name.get(stem, [])
    for cid in candidates:
        if nodes_by_id.get(cid, {}).get("type") in prefer_types:
            return cid
    return candidates[0] if candidates else None


def enrich_graph_with_cast(graph: dict[str, Any]) -> dict[str, Any]:
    run_dir = _latest_cast_run()
    if not run_dir:
        print("CAST enrichment skipped: no results under cast-delivery/cast-results/TELCO-TIER4/")
        return graph

    deep = run_dir / "deep-analysis" / "deep-analysis"
    meta = json.loads((run_dir / "metadata.json").read_text(encoding="utf-8"))
    files_summary = json.loads((deep / "FilesSummary.json").read_text(encoding="utf-8"))
    categories = json.loads((deep / "CategoriesSummary.json").read_text(encoding="utf-8"))
    result_dir = deep / "resultByFile"

    pid = "project:level4_telco_tier4"
    nodes: list[dict[str, Any]] = list(graph["nodes"])
    rels: list[dict[str, Any]] = list(graph["relationships"])
    nodes_by_id = {n["id"]: n for n in nodes}
    by_name = _index_nodes(nodes)
    seen_rels: set[tuple[str, str, str]] = {
        (r["source_id"], r["relationship_type"], r["target_id"]) for r in rels
    }

    def add_rel(source: str, rtype: str, target: str, **props: Any) -> None:
        key = (source, rtype, target)
        if key in seen_rels:
            return
        seen_rels.add(key)
        entry: dict[str, Any] = {"source_id": source, "relationship_type": rtype, "target_id": target}
        if props:
            entry["properties"] = props
        rels.append(entry)

    def add_node(node: dict[str, Any]) -> None:
        if node["id"] not in nodes_by_id:
            nodes.append(node)
            nodes_by_id[node["id"]] = node

    run_id = _cid("cast_run", run_dir.name)
    add_node(
        {
            "id": run_id,
            "type": "CastAnalysisRun",
            "name": run_dir.name,
            "content": json.dumps(meta, indent=2)[:4000],
            "semantic_description": (
                f"CAST Imaging analysis of TELCO-TIER4 — {meta.get('nbLocs', 0)} LOC, "
                f"appGuid {meta.get('appGuid', '')}"
            ),
            "metadata": {
                "cast_run_folder": str(run_dir),
                "profiler_guid": meta.get("profilerGuid"),
                "app_guid": meta.get("appGuid"),
                "nb_locs": meta.get("nbLocs"),
                "languages": meta.get("languages", []),
                "chunking_strategy": "cast_imaging",
                "evidence": "cast_analyzer",
            },
            "relationships": [],
            "extra_labels": ["CastAnalysisRun", "KnowledgeChunk", "CastAnalyzed"],
        }
    )
    add_rel(run_id, "ANALYZES", pid)
    add_rel(pid, "HAS_CAST_RUN", run_id)

    for lang in meta.get("languages", []):
        lid = _cid("cast_language", lang.replace(" ", "_"))
        add_node(
            {
                "id": lid,
                "type": "Technology",
                "name": lang,
                "content": lang,
                "semantic_description": f"CAST-detected technology: {lang}",
                "metadata": {"chunking_strategy": "cast_profiler", "evidence": "cast_analyzer"},
                "relationships": [],
                "extra_labels": ["Technology", "KnowledgeChunk", "CastAnalyzed"],
            }
        )
        add_rel(lid, "BELONGS_TO", pid)
        add_rel(pid, "USES_TECHNOLOGY", lid)

    rule_nodes: dict[int, str] = {}
    for cat in categories:
        cat_id = _cid("quality_cat", str(cat["id"]))
        add_node(
            {
                "id": cat_id,
                "type": "QualityCategory",
                "name": cat["category"],
                "content": f"Total violations: {cat.get('totalViolations', 0)}",
                "semantic_description": (
                    f"CAST ISO category {cat['category']} — {cat.get('totalViolations', 0)} violations"
                ),
                "metadata": {
                    "category_id": cat["id"],
                    "total_violations": cat.get("totalViolations", 0),
                    "evidence": "cast_analyzer",
                },
                "relationships": [],
                "extra_labels": ["QualityCategory", "KnowledgeChunk", "CastAnalyzed"],
            }
        )
        add_rel(cat_id, "BELONGS_TO", pid)

        for rule in cat.get("listOfRules", []):
            rid = rule["id"]
            if rid not in rule_nodes:
                rule_id = _cid("quality_rule", str(rid))
                rule_nodes[rid] = rule_id
                add_node(
                    {
                        "id": rule_id,
                        "type": "QualityRule",
                        "name": rule["violationName"],
                        "content": rule["violationName"],
                        "semantic_description": f"CAST quality rule: {rule['violationName']}",
                        "metadata": {
                            "violation_id": rid,
                            "violation_name": rule["violationName"],
                            "evidence": "cast_analyzer",
                        },
                        "relationships": [],
                        "extra_labels": ["QualityRule", "KnowledgeChunk", "CastAnalyzed"],
                    }
                )
                add_rel(rule_id, "BELONGS_TO", pid)
            add_rel(rule_nodes[rid], "IN_CATEGORY", cat_id)

    violations_by_stem: dict[str, int] = {}
    for f in files_summary:
        fname = f.get("filename", "")
        stem = _stem(fname)
        violations = int(f.get("number of violations", 0) or 0)
        violations_by_stem[stem] = violations
        fpath = _norm_repo_path(f.get("filepath", fname))
        ext = fname.rsplit(".", 1)[-1].lower() if "." in fname else ""
        prefer = {"CobolProgram"} if ext == "cbl" else {"JclJob"} if ext == "jcl" else {"Copybook", "BmsMap"}
        target = _pick_target(by_name, stem, prefer, nodes_by_id)
        if target and target in nodes_by_id:
            meta_n = nodes_by_id[target].setdefault("metadata", {})
            meta_n["cast_violations_count"] = violations
            meta_n["cast_source_path"] = fpath
            meta_n["cast_run"] = run_dir.name
            meta_n["evidence"] = "cast_analyzer"
            add_rel(target, "ANALYZED_IN", run_id, violations_count=violations)

    if result_dir.exists():
        for rf in sorted(result_dir.glob("*.json")):
            data = json.loads(rf.read_text(encoding="utf-8"))
            src_file = Path(data.get("file", "")).name
            if not src_file:
                continue
            stem = _stem(src_file)
            ext = src_file.rsplit(".", 1)[-1].lower()
            prefer = {"CobolProgram"} if ext == "cbl" else {"JclJob"} if ext == "jcl" else set()
            target = _pick_target(by_name, stem, prefer, nodes_by_id)
            if not target:
                continue

            for v in data.get("ViolationList", []):
                vid = v.get("ViolationId")
                if vid is None:
                    continue
                rule_id = rule_nodes.get(vid)
                if not rule_id:
                    rule_id = _cid("quality_rule", str(vid))
                    rule_nodes[vid] = rule_id
                    add_node(
                        {
                            "id": rule_id,
                            "type": "QualityRule",
                            "name": v.get("ViolationName", f"Rule {vid}"),
                            "content": v.get("ViolationName", ""),
                            "semantic_description": f"CAST rule: {v.get('ViolationName', '')}",
                            "metadata": {"violation_id": vid, "evidence": "cast_analyzer"},
                            "relationships": [],
                            "extra_labels": ["QualityRule", "KnowledgeChunk", "CastAnalyzed"],
                        }
                    )
                    add_rel(rule_id, "BELONGS_TO", pid)

                bookmarks = []
                for occ in v.get("Violations", []):
                    for bm in occ.get("bookmarks", []):
                        bookmarks.append(bm)

                add_rel(
                    target,
                    "HAS_CAST_VIOLATION",
                    rule_id,
                    violations_count=v.get("ViolationsCount", 0),
                    violation_name=v.get("ViolationName", ""),
                    bookmarks=json.dumps(bookmarks[:25]),
                    cast_violation_id=vid,
                )

    # Link documented anti-patterns to CAST rules that prove them
    for ap_key, rule_ids in ANTI_PATTERN_RULES.items():
        candidates = [
            _cid("anti", ap_key),
            _cid("ap", ap_key),
            _cid("anti", ap_key.replace("telrat01_", "")),
        ]
        ap_node_id = next((c for c in candidates if c in nodes_by_id), None)
        if not ap_node_id:
            continue
        for rid in rule_ids:
            rule_node = rule_nodes.get(rid)
            if rule_node:
                add_rel(ap_node_id, "VALIDATED_BY_CAST", rule_node, cast_rule_id=rid)

    base_nodes = graph["metadata"].get("_base_nodes", 0)
    added_nodes = len(nodes) - base_nodes if base_nodes else 0
    graph["nodes"] = nodes
    graph["relationships"] = rels
    graph["metadata"]["cast_enriched"] = True
    graph["metadata"]["cast_run"] = run_dir.name
    graph["metadata"]["cast_app_guid"] = meta.get("appGuid")
    graph["metadata"]["cast_violations_total"] = sum(violations_by_stem.values())
    graph["metadata"]["cast_enriched_at"] = datetime.now(timezone.utc).isoformat()
    graph["metadata"]["node_count"] = len(nodes)
    graph["metadata"]["relationship_count"] = len(rels)
    print(
        f"CAST enrichment: +{added_nodes} nodes, run {run_dir.name}, "
        f"{sum(violations_by_stem.values())} total violations across {len(violations_by_stem)} artifacts"
    )
    return graph


def enrich_graph_with_cast_safe(graph: dict[str, Any]) -> dict[str, Any]:
    graph["metadata"]["_base_nodes"] = len(graph["nodes"])
    graph["metadata"]["_base_rels"] = len(graph["relationships"])
    try:
        return enrich_graph_with_cast(graph)
    except Exception as exc:
        print(f"CAST enrichment failed (graph still usable): {exc}")
        return graph

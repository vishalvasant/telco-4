#!/usr/bin/env python3
"""Ingest Level-4 Telco knowledge graph into Neo4j database 'telecom'."""

from __future__ import annotations

import json
import os
import sys
from pathlib import Path

from neo4j import GraphDatabase

GRAPH_JSON = Path(__file__).resolve().parent / "level4_knowledge_graph.json"
NEO4J_URI = os.environ.get("NEO4J_URI", "bolt://localhost:7687")
NEO4J_USER = os.environ.get("NEO4J_USERNAME", "neo4j")
NEO4J_PASSWORD = os.environ.get("NEO4J_PASSWORD", "password")
NEO4J_DATABASE = os.environ.get("NEO4J_DATABASE", "telecom")
PROJECT_TAG = "Level-4-TELCO-TIER4"


def _labels(node: dict) -> str:
    seen = set()
    labels = []
    for lbl in ["KnowledgeChunk", "GraphNode"] + (node.get("extra_labels") or []) + [node.get("type", "Entity")]:
        if lbl and lbl not in seen:
            seen.add(lbl)
            labels.append(lbl)
    return ":".join(labels)


def resolve_database(driver) -> str:
    db = NEO4J_DATABASE
    if db == "neo4j":
        return db
    try:
        with driver.session(database="system") as s:
            existing = {r["name"] for r in s.run("SHOW DATABASES").data()}
            if db not in existing:
                s.run(f"CREATE DATABASE `{db}` IF NOT EXISTS")
                print(f"Created database: {db}")
        return db
    except Exception as e:
        err = str(e)
        if "UnsupportedAdministrationCommand" in err or "Unsupported administration" in err:
            print(f"Neo4j Community: using default database 'neo4j' (requested '{db}')")
            return "neo4j"
        raise


def ingest(clear: bool = True) -> None:
    if not GRAPH_JSON.exists():
        raise FileNotFoundError(f"Run build_knowledge_graph.py first. Missing: {GRAPH_JSON}")

    with open(GRAPH_JSON, encoding="utf-8") as f:
        graph = json.load(f)

    driver = GraphDatabase.driver(NEO4J_URI, auth=(NEO4J_USER, NEO4J_PASSWORD))
    database = resolve_database(driver)

    with driver.session(database=database) as session:
        if clear:
            print(f"Clearing GraphNode data in '{database}' for project {PROJECT_TAG}...")
            session.run(
                "MATCH (n:GraphNode {project: $project}) DETACH DELETE n",
                {"project": PROJECT_TAG},
            )

        print(f"Creating {len(graph['nodes'])} nodes...")
        for node in graph["nodes"]:
            labels = _labels(node)
            meta = node.get("metadata") or {}
            session.run(
                f"""
                CREATE (n:{labels})
                SET n.id = $id, n.name = $name, n.type = $type, n.content = $content,
                    n.summary = $summary, n.semantic_description = $semantic_description,
                    n.purpose = $purpose, n.what_it_does = $what_it_does,
                    n.domain_context = $domain_context, n.key_facts = $key_facts,
                    n.source_path = $source_path, n.chunking_strategy = $chunking_strategy,
                    n.program_id = $program_id, n.line_start = $line_start, n.line_end = $line_end,
                    n.evidence = $evidence, n.project = $project, n.metadata_json = $metadata_json,
                    n.cast_violations_count = $cast_violations_count, n.cast_run = $cast_run
                """,
                {
                    "id": node["id"],
                    "name": node["name"],
                    "type": node["type"],
                    "content": (node.get("content") or "")[:8000],
                    "summary": node.get("summary", ""),
                    "semantic_description": node.get("semantic_description", ""),
                    "purpose": meta.get("purpose", ""),
                    "what_it_does": meta.get("what_it_does", ""),
                    "domain_context": meta.get("domain_context", ""),
                    "key_facts": json.dumps(meta.get("key_facts", [])),
                    "source_path": meta.get("source_path", ""),
                    "chunking_strategy": meta.get("chunking_strategy", ""),
                    "program_id": meta.get("program_id", ""),
                    "line_start": meta.get("line_start", 0),
                    "line_end": meta.get("line_end", 0),
                    "evidence": meta.get("evidence", "verified"),
                    "cast_violations_count": meta.get("cast_violations_count", 0),
                    "cast_run": meta.get("cast_run", ""),
                    "project": PROJECT_TAG,
                    "metadata_json": json.dumps(meta),
                },
            )

        print(f"Creating {len(graph['relationships'])} relationships...")
        fail = 0
        for rel in graph["relationships"]:
            rtype = rel["relationship_type"].replace(" ", "_").replace("-", "_").upper()
            if not rtype.isidentifier():
                rtype = "RELATED_TO"
            props = rel.get("properties") or {}
            try:
                session.run(
                    f"""
                    MATCH (a:GraphNode {{id: $source_id, project: $project}})
                    MATCH (b:GraphNode {{id: $target_id, project: $project}})
                    MERGE (a)-[r:{rtype}]->(b)
                    SET r.project = $project,
                        r.violations_count = $violations_count,
                        r.violation_name = $violation_name,
                        r.bookmarks = $bookmarks,
                        r.cast_violation_id = $cast_violation_id,
                        r.cast_rule_id = $cast_rule_id
                    """,
                    {
                        "source_id": rel["source_id"],
                        "target_id": rel["target_id"],
                        "project": PROJECT_TAG,
                        "violations_count": props.get("violations_count", 0),
                        "violation_name": props.get("violation_name", ""),
                        "bookmarks": props.get("bookmarks", ""),
                        "cast_violation_id": props.get("cast_violation_id", 0),
                        "cast_rule_id": props.get("cast_rule_id", 0),
                    },
                )
            except Exception as e:
                fail += 1
                print(f"  skip {rel['source_id']} -> {rel['target_id']}: {e}")

        for stmt in [
            "CREATE INDEX graph_node_id IF NOT EXISTS FOR (n:GraphNode) ON (n.id)",
            "CREATE INDEX graph_node_name IF NOT EXISTS FOR (n:GraphNode) ON (n.name)",
            "CREATE INDEX graph_node_project IF NOT EXISTS FOR (n:GraphNode) ON (n.project)",
            "CREATE FULLTEXT INDEX telecom_semantic IF NOT EXISTS FOR (n:KnowledgeChunk) ON EACH [n.summary, n.semantic_description, n.name]",
        ]:
            try:
                session.run(stmt)
            except Exception:
                pass

        stats = session.run(
            """
            MATCH (n:GraphNode {project: $project})
            RETURN count(n) AS nodes,
                   sum(CASE WHEN n.summary IS NOT NULL AND n.summary <> '' THEN 1 ELSE 0 END) AS with_summary
            """,
            {"project": PROJECT_TAG},
        ).single()
        rel_stats = session.run(
            """
            MATCH (a:GraphNode {project: $project})-[r]->(b:GraphNode {project: $project})
            RETURN count(r) AS rels
            """,
            {"project": PROJECT_TAG},
        ).single()
        print(
            f"Done. Nodes: {stats['nodes']}, with summary: {stats['with_summary']}, "
            f"relationships: {rel_stats['rels']}, rel failures: {fail}"
        )
        print(f"Neo4j Browser: select database '{database}'")

    driver.close()


if __name__ == "__main__":
    clear = "--no-clear" not in sys.argv
    ingest(clear=clear)

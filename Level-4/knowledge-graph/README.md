# Level-4 Telco Tier-4 — Knowledge Graph

Semantic knowledge graph for the CAST-ready telecom billing estate (`TELCO-MAINFRAME-DEMO-TIER4`), including reverse-engineering docs. Ingested into Neo4j database **`telecom`**.

## Quick start

```bash
cd Level-4/knowledge-graph

# Build graph JSON (source + reverse-engineering markdown + CAST delivery)
python3 build_knowledge_graph.py

# Ingest into Neo4j
export NEO4J_URI=bolt://localhost:7687
export NEO4J_USERNAME=neo4j
export NEO4J_PASSWORD=password
export NEO4J_DATABASE=telecom
python3 ingest_to_neo4j.py

# Or one-shot:
chmod +x run_kg.sh && ./run_kg.sh
```

## Neo4j Browser

1. Open http://localhost:7474  
2. **Select database `telecom`** in the dropdown  
3. Example queries:

```cypher
// All Level-4 nodes
MATCH (n:GraphNode {project: 'Level-4-TELCO-TIER4'})
RETURN n.type, n.name, n.summary
LIMIT 25
```

```cypher
// Rating call chain
MATCH (a:GraphNode {project: 'Level-4-TELCO-TIER4'})-[r:CALLS_PROGRAM]->(b)
WHERE a.name IN ['TELRAT01', 'TELDSC01', 'TELTAX01']
RETURN a.name, type(r), b.name
```

```cypher
// Cross-app VSAM coupling (migration blocker)
MATCH (p:GraphNode {project: 'Level-4-TELCO-TIER4', name: 'TELPAY01'})-[r:CROSS_APP_ACCESS]->(d)
RETURN p.name, d.name, d.summary
```

```cypher
// Full-text search
CALL db.index.fulltext.queryNodes('telecom_semantic', 'cross-app VSAM')
YIELD node, score
RETURN node.name, node.summary, score
LIMIT 10
```

```cypher
// CAST-validated ALTER anti-pattern on TELRAT01
MATCH (p:GraphNode {project: 'Level-4-TELCO-TIER4', name: 'TELRAT01'})
      -[v:HAS_CAST_VIOLATION]->(r:QualityRule)
WHERE v.violation_name CONTAINS 'ALTER'
RETURN p.name, v.violation_name, v.bookmarks, v.violations_count
```

```cypher
// Programs ranked by CAST violation count
MATCH (n:CobolProgram {project: 'Level-4-TELCO-TIER4'})
WHERE n.cast_violations_count > 0
RETURN n.name, n.cast_violations_count
ORDER BY n.cast_violations_count DESC
```

## Graph contents

| Node type | Source |
|-----------|--------|
| Project, Application (TELAPP1/2) | README boundaries |
| CobolProgram, CodeChunk, CicsChunk, SqlChunk | BATCH/, ONLINE/ |
| Copybook, BmsMap | COPYBOOKS/, ONLINE/BMS/ |
| JclJob | JCL/, VSAM/, PROCS/ |
| VsamDataset, DdName | README + DD analysis |
| CicsTransaction | TMEN, TINQ, TPAY, TCNF |
| AntiPattern, BusinessRule | Known defects |
| Db2Table, Db2Ddl | TELDDL01.sql |
| DocChunk | reverse-engineering/*.md |
| CastAnalysisRun, QualityRule, QualityCategory | `../cast-delivery/cast-results/TELCO-TIER4/` |
| AssemblerProgram, RexxScript | HLASM/, REXX/ |

## Key relationships

| Relationship | Meaning |
|--------------|---------|
| BELONGS_TO | Entity part of project/app |
| EXECUTES_PROGRAM | JCL runs program |
| CALLS_PROGRAM | COBOL CALL chain |
| CROSS_APP_ACCESS | TELAPP2 → TELAPP1 VSAM |
| FOLLOWS | Batch run order |
| DOCUMENTS | Doc chunk describes project |
| HAS_CAST_VIOLATION | Program → CAST ISO rule (with line bookmarks) |
| VALIDATED_BY_CAST | AntiPattern → CAST rule proof |
| HAS_CAST_RUN | Project → CAST analysis run |
| ANALYZED_IN | Artifact analyzed in CAST run |

## Files

| File | Purpose |
|------|---------|
| `build_knowledge_graph.py` | Agentic chunks from code + docs + CAST |
| `cast_enrichment.py` | Merge CAST delivery into graph |
| `semantic_enrichment.py` | Plain-English summaries |
| `ingest_to_neo4j.py` | Load into Neo4j `telecom` DB |
| `level4_knowledge_graph.json` | Generated export |
| `run_kg.sh` | Build + ingest script |

## Dependencies

```bash
pip install neo4j
```

## Related paths

| Path | Role |
|------|------|
| `../cast-delivery/` | CAST Imaging analysis (enriches KG) |
| `../TELCO-MAINFRAME-DEMO-TIER4/` | Source estate |
| `../../mainframe-hercules/projects/level4/` | Hercules TK5 lab |

---
name: KAGDiscovery
description: Queries Level-4 knowledge graph (Neo4j/KAG) for COBOL programs, business rules, and migration boundaries. Read-only.
user-invokable: true
---

# KAG Discovery Agent

Extracts **migration intelligence** from the Level-4 knowledge graph for use by BacklogPlanner and MigrationPlanner.

## Sources (priority order)

1. **Neo4j** — database `telecom` via KAG MCP or `user-neo4j-local`
2. **JSON export** — `Level-4/knowledge-graph/level4_knowledge_graph.json`
3. **Reverse-engineering** — `Level-4/reverse-engineering/ArchitectureCoreDocument.md`, `BusinessLogicDocumentation.md`

## Before querying

```bash
# Optional: ensure graph is loaded
cd Level-4/knowledge-graph && ./run_kg.sh
```

## Cypher queries (Neo4j)

```cypher
// Programs in billing pipeline
MATCH (n:GraphNode)
WHERE n.project CONTAINS 'Level-4' AND n.type = 'CobolProgram'
RETURN n.name, n.summary LIMIT 30

// Business rules
MATCH (n:GraphNode)
WHERE n.type = 'BusinessRule'
RETURN n.name, n.semantic_description LIMIT 20

// Cross-app coupling (TELAPP2)
MATCH (a)-[r]->(b)
WHERE a.name CONTAINS 'TELPAY' OR b.name CONTAINS 'TELSUBFN'
RETURN a.name, type(r), b.name LIMIT 20
```

Adapt node labels to actual graph schema if different.

## Output

Save to `Level-4/migration-agents/reports/kag-discovery-{date}.md`:

1. **Program inventory** — batch vs CICS, TELAPP1 vs TELAPP2
2. **Pipeline order** — CDR → rating → billing → payment
3. **Shared datasets** — TELSUBFN, TELBILLN coupling points
4. **Business rules** — BR-* IDs with source program
5. **Recommended epic boundaries** — for BacklogPlanner
6. **Risks** — from graph anti-pattern nodes if present

## Rules

- ✅ Read-only — never modify graph or source
- ✅ Cite `source_path` from graph metadata when available
- ❌ Do not create Jira tickets
- ❌ Do not write Java code

## Invocation

```
@KAGDiscovery Summarize billing pipeline programs and coupling for BacklogPlanner

@KAGDiscovery What business rules apply to TELCDR01 validation?
```
